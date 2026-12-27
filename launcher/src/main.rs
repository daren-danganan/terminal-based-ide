//! `nv`: one Neovim folder, with sessions you can leave and come back to.
//!
//! The same program has three names. `nv` starts sessions, `bin/nvim` runs the
//! Neovim in this folder, and `bin/shell` runs your shell inside it with your
//! own environment. `lib/setup.lua` finds Java and Node and downloads the rest.

mod download;
mod session;

use std::env;
use std::ffi::{OsStr, OsString};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{exit, Command};

const USAGE: &str = "\
nv [name]     attach to a session, or start it (default name: main)
nv -l         list running sessions
nv --update   update plugins and language tools
nv --doctor   show which Java, Node and Python it uses
nv --help     show this, and the first keys to know
To end a session, run :qa inside it.";

const FIRST_KEYS: &str = "\
First keys:
  Ctrl+\\ ?             all keys, from anywhere, shells included
  Space k              the same, from a file
  Space h              a guide to your first 10 minutes
  F1                   search every command
  Ctrl+p               go to a file
  Ctrl+h j k l         move between panes
  Ctrl+\\ v, Ctrl+\\ s   new shell to the right, or below
  Space g g            commit with lazygit
  Ctrl+\\ d             leave the session running; nv brings it back";

/// What Neovim gets changed, and `bin/shell` puts back.
const CHANGED: [&str; 6] =
    ["PATH", "JAVA_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME", "XDG_CACHE_HOME"];

pub type Result<T> = std::result::Result<T, String>;

fn main() {
    let args: Vec<OsString> = env::args_os().collect();
    let called = args.first().and_then(|a| Path::new(a).file_stem()).and_then(OsStr::to_str).unwrap_or("nv");
    let result = root().and_then(|root| match called {
        "nvim" => editor(&root, &args[1..]),
        "shell" => shell(&root, &args[1..]),
        _ => launcher(&root, &args[1..]),
    });
    match result {
        Ok(code) => exit(code),
        Err(message) => {
            eprintln!("nv: {message}");
            exit(1)
        }
    }
}

/// The folder that holds `nv`, whatever link or copy started it.
fn root() -> Result<PathBuf> {
    let mut exe = env::current_exe().map_err(|e| format!("can't find this program: {e}"))?;
    if cfg!(unix) {
        exe = exe.canonicalize().unwrap_or(exe);
    }
    let dir = exe.parent().ok_or("can't find this folder")?;
    let copied = dir.file_name() == Some(OsStr::new("bin")); // on Windows, bin holds copies
    Ok(if copied { dir.parent().unwrap_or(dir) } else { dir }.to_path_buf())
}

fn launcher(root: &Path, args: &[OsString]) -> Result<i32> {
    let arg = match args {
        [] => "main",
        [one] => one.to_str().unwrap_or(""),
        _ => "",
    };
    let sessions = session::Sessions::new(root);
    match arg {
        "--help" | "-h" | "help" => {
            println!("{USAGE}\n\n{FIRST_KEYS}\n\nGuide:     {}\nEvery key: {}", root.join("GUIDE.md").display(), root.join("KEYS.md").display());
            return Ok(0);
        }
        "-l" => {
            sessions.running().iter().for_each(|name| println!("{name}"));
            return Ok(0);
        }
        "--update" | "--doctor" => {
            prepare(root)?;
            return setup(root, &arg[2..]);
        }
        name if !session::valid(name) => {
            eprintln!("{USAGE}");
            return Ok(2);
        }
        _ => {}
    }
    if env::var_os("NVIM").is_some() {
        return Err("already inside Neovim; press Ctrl-\\ w to switch sessions".into());
    }
    prepare(root)?;
    let code = setup(root, "ensure")?;
    if code != 0 {
        return Ok(code);
    }

    let address = sessions.address(arg)?;
    let mut command = editor_command(root)?;
    command.env("NV_SESSION", arg);
    if sessions.alive(arg) {
        command.arg("--remote-ui").arg("--server").arg(address);
    } else {
        sessions.register(arg)?;
        command.arg("--listen").arg(address).arg("+NvShell");
    }
    replace_with(command)
}

/// Neovim itself, and the other two names of this program.
fn prepare(root: &Path) -> Result<()> {
    download::neovim(root)?;
    let bin = root.join("bin");
    fs::create_dir_all(&bin).map_err(|e| format!("can't create {}: {e}", bin.display()))?;
    for name in ["nvim", "shell"] {
        #[cfg(unix)]
        if !bin.join(name).exists() {
            let _ = std::os::unix::fs::symlink("../nv", bin.join(name));
        }
        #[cfg(windows)]
        {
            // Links need extra rights on Windows. A copy in use can't be
            // replaced, and then the older one stays until the next start.
            let from = root.join("nv.exe");
            let to = bin.join(name).with_extension("exe");
            let stamp = |p: &Path| fs::metadata(p).ok().map(|m| (m.len(), m.modified().ok()));
            if stamp(&from) != stamp(&to) {
                let _ = fs::copy(from, to);
            }
        }
    }
    Ok(())
}

fn setup(root: &Path, task: &str) -> Result<i32> {
    let mut command = Command::new(neovim(root));
    command.args(["--clean", "-l"]).arg(root.join("lib").join("setup.lua")).arg(task).env("NV_ROOT", root);
    let status = command.status().map_err(|e| format!("can't run Neovim: {e}"))?;
    Ok(status.code().unwrap_or(1))
}

fn neovim(root: &Path) -> PathBuf {
    let name = if cfg!(windows) { "nvim.exe" } else { "nvim" };
    root.join("tools").join(format!("nvim-{}", download::NEOVIM)).join("bin").join(name)
}

fn editor(root: &Path, args: &[OsString]) -> Result<i32> {
    let mut command = editor_command(root)?;
    command.args(args);
    replace_with(command)
}

/// Neovim with its config, data and tools in this folder.
fn editor_command(root: &Path) -> Result<Command> {
    let saved = fs::read_to_string(root.join("state").join("env"))
        .map_err(|_| "this folder isn't set up yet; run nv first".to_string())?;
    let all = |key: &str| -> Vec<PathBuf> {
        saved.lines().filter_map(|l| l.split_once('=')).filter(|(k, _)| *k == key).map(|(_, v)| v.into()).collect()
    };

    let mut command = Command::new(neovim(root));
    for name in CHANGED {
        let outer = format!("NV_OUTER_{name}");
        match env::var_os(name) {
            Some(value) => command.env(outer, value),
            None => command.env_remove(outer),
        };
    }
    command.env("NV_ROOT", root);
    for (name, dir) in [("CONFIG", "config"), ("DATA", "data"), ("STATE", "state"), ("CACHE", "cache")] {
        command.env(format!("XDG_{name}_HOME"), root.join(dir));
    }
    if let Some(java) = all("JAVA_HOME").first() {
        command.env("JAVA_HOME", java);
    }
    let yours = env::var_os("PATH").unwrap_or_default();
    let path = all("FIRST").into_iter().chain(env::split_paths(&yours)).chain(all("LAST"));
    command.env("PATH", env::join_paths(path).map_err(|e| e.to_string())?);
    Ok(command)
}

/// Your shell, or the program after `--run`, with your own environment.
fn shell(root: &Path, args: &[OsString]) -> Result<i32> {
    let mut path = env::var_os("NV_OUTER_PATH").or_else(|| env::var_os("PATH")).unwrap_or_default();
    let bin = root.join("bin");
    if !env::split_paths(&path).any(|p| p == bin) {
        let with_bin = std::iter::once(bin).chain(env::split_paths(&path));
        path = env::join_paths(with_bin).map_err(|e| e.to_string())?;
    }

    let mut command = match args {
        [run, program, rest @ ..] if run == "--run" => {
            let mut command = Command::new(program);
            command.args(rest);
            command
        }
        _ => {
            let mut command = Command::new(your_shell(&path));
            if cfg!(windows) && args.is_empty() {
                command.arg("-NoLogo");
            }
            command.args(args);
            command
        }
    };
    if env::var_os("NV_OUTER_PATH").is_some() {
        for name in CHANGED {
            let outer = format!("NV_OUTER_{name}");
            match env::var_os(&outer) {
                Some(value) => command.env(name, value),
                None => command.env_remove(name),
            };
            command.env_remove(outer);
        }
    }
    command.env("PATH", path);
    replace_with(command)
}

fn your_shell(path: &OsStr) -> OsString {
    if cfg!(windows) {
        let newer = env::split_paths(path).any(|dir| dir.join("pwsh.exe").is_file());
        return if newer { "pwsh.exe" } else { "powershell.exe" }.into();
    }
    env::var_os("SHELL").unwrap_or_else(|| "/bin/sh".into())
}

#[cfg(unix)]
fn replace_with(mut command: Command) -> Result<i32> {
    use std::os::unix::process::CommandExt;
    let error = command.exec();
    Err(format!("can't run {}: {error}", command.get_program().to_string_lossy()))
}

#[cfg(windows)]
fn replace_with(mut command: Command) -> Result<i32> {
    let status = command.status();
    let status = status.map_err(|e| format!("can't run {}: {e}", command.get_program().to_string_lossy()))?;
    Ok(status.code().unwrap_or(1))
}
