pub mod client;
pub mod config;
pub mod detect;
pub mod grub;
pub mod hyprland;
pub mod inspect;
pub mod profile;
pub mod protocol;
pub mod server;
pub mod setup;
pub mod system;
pub mod updates;
pub mod wallpaper;
pub mod weather;

pub const VERSION: &str = env!("CARGO_PKG_VERSION");
