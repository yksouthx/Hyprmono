//! Profiles: the list of what a user can choose, and a recommendation.
//!
//! The list lives in `onyx/config/profiles.tsv`, which the installer reads as
//! well, so the profiles the installer offers and the modes `onyx-core`
//! accepts cannot drift apart. What a profile does to the running desktop is
//! code (`config::Settings::sample_interval` and the shell's QML) and is
//! described in `onyx/docs/PERFORMANCE.md`.

use serde::Serialize;

const PROFILE_MANIFEST: &str = include_str!("../../config/profiles.tsv");

/// One line of `onyx/config/profiles.tsv`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct ProfileInfo {
    pub name: String,
    /// False for runtime-only modes (gaming) that cannot be chosen at install.
    pub installable: bool,
    /// The profile's name in the project specification; empty for none.
    pub spec_name: String,
    /// Optional packages (from `packages.tsv`) this profile installs.
    pub packages: Vec<String>,
    pub summary: String,
}

fn dash_to_empty(value: &str) -> &str {
    if value == "-" {
        ""
    } else {
        value
    }
}

/// Parse the manifest. A malformed line is an error naming the line, so a bad
/// edit fails the unit test below instead of silently dropping a profile.
pub fn parse_manifest(text: &str) -> Result<Vec<ProfileInfo>, String> {
    let mut profiles: Vec<ProfileInfo> = Vec::new();
    for (index, line) in text.lines().enumerate() {
        let line = line.trim_end();
        if line.trim().is_empty() || line.starts_with('#') {
            continue;
        }
        let number = index + 1;
        let fields: Vec<&str> = line.split('\t').collect();
        let [name, install, spec, packages, summary] = fields[..] else {
            return Err(format!("line {number}: expected 5 tab-separated fields"));
        };
        if name.is_empty() || name == "-" {
            return Err(format!("line {number}: empty profile name"));
        }
        if profiles.iter().any(|profile| profile.name == name) {
            return Err(format!("line {number}: duplicate profile {name}"));
        }
        let installable = match install {
            "yes" => true,
            "no" => false,
            other => {
                return Err(format!(
                    "line {number}: install must be yes or no, got {other:?}"
                ))
            }
        };
        profiles.push(ProfileInfo {
            name: name.into(),
            installable,
            spec_name: dash_to_empty(spec).into(),
            packages: dash_to_empty(packages)
                .split(',')
                .filter(|package| !package.is_empty())
                .map(str::to_string)
                .collect(),
            summary: summary.into(),
        });
    }
    Ok(profiles)
}

pub fn profiles() -> Vec<ProfileInfo> {
    // The manifest is embedded and covered by `manifest_is_well_formed`, so a
    // parse failure here cannot happen in a tested build.
    parse_manifest(PROFILE_MANIFEST).unwrap_or_default()
}

/// Memory at or below which `minimal` is recommended. `MemTotal` is a little
/// less than the installed size, so a "4 GB" machine reports about 3.7 GiB.
pub const LOW_MEMORY_MIB: u64 = 4096;
/// Logical cores at or below which `minimal` is recommended.
pub const LOW_CORE_COUNT: usize = 2;

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Recommendation {
    pub profile: String,
    pub reason: String,
}

/// Suggest a profile from memory and core count.
///
/// This is a heuristic, not a measurement: it only recognizes machines that
/// are small enough that running the full effects is a poor default. It never
/// recommends `visual`; Full Visual is a choice, not a default. Measured
/// per-profile costs are planned work (see `onyx/docs/ROADMAP.md`).
pub fn recommend(total_mib: u64, logical_cores: usize) -> Recommendation {
    if total_mib == 0 {
        return Recommendation {
            profile: "balanced".into(),
            reason: "the amount of memory could not be read; using the default".into(),
        };
    }
    if total_mib <= LOW_MEMORY_MIB {
        return Recommendation {
            profile: "minimal".into(),
            reason: format!(
                "{total_mib} MiB of RAM is at or below the {LOW_MEMORY_MIB} MiB threshold"
            ),
        };
    }
    if logical_cores <= LOW_CORE_COUNT {
        return Recommendation {
            profile: "minimal".into(),
            reason: format!(
                "{logical_cores} logical cores is at or below the {LOW_CORE_COUNT} core threshold"
            ),
        };
    }
    Recommendation {
        profile: "balanced".into(),
        reason: format!(
            "{total_mib} MiB of RAM and {logical_cores} logical cores are above the low-resource thresholds"
        ),
    }
}

/// What the profile section of the inspect report carries.
#[derive(Debug, Clone, Serialize)]
pub struct ProfileAdvice {
    /// The profile in an existing `settings.toml`; empty when none exists.
    pub current: String,
    pub recommended: String,
    pub reason: String,
    pub available: Vec<ProfileInfo>,
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::config::MODES;

    #[test]
    fn manifest_is_well_formed() {
        let list = parse_manifest(PROFILE_MANIFEST).expect("profiles.tsv must parse");
        assert_eq!(list.len(), 4, "manifest looks truncated or has extra rows");
        let by_name = |name: &str| list.iter().find(|p| p.name == name).unwrap();
        assert!(by_name("balanced").installable);
        assert!(by_name("minimal").installable);
        assert_eq!(by_name("minimal").spec_name, "Minimal / Performance");
        assert_eq!(by_name("visual").spec_name, "Full Visual");
        assert!(!by_name("gaming").installable);
    }

    #[test]
    fn manifest_and_modes_agree() {
        let mut from_manifest: Vec<String> = profiles().into_iter().map(|p| p.name).collect();
        let mut from_code: Vec<String> = MODES.iter().map(|mode| mode.to_string()).collect();
        from_manifest.sort();
        from_code.sort();
        assert_eq!(
            from_manifest, from_code,
            "profiles.tsv and config::MODES list different profiles"
        );
    }

    #[test]
    fn profile_packages_exist_in_the_package_manifest() {
        let optional = crate::inspect::manifest_optional_packages();
        for profile in profiles() {
            for package in &profile.packages {
                assert!(
                    optional.contains(package),
                    "profile {} installs {package}, which packages.tsv does not list as optional",
                    profile.name
                );
            }
        }
        let visual = profiles().into_iter().find(|p| p.name == "visual").unwrap();
        assert_eq!(visual.packages, ["cava"]);
    }

    #[test]
    fn malformed_manifests_are_rejected() {
        let row = |install: &str| format!("x\t{install}\t-\t-\tsummary\n");
        assert!(parse_manifest(&row("yes")).is_ok());
        assert!(parse_manifest(&row("maybe"))
            .unwrap_err()
            .contains("yes or no"));
        assert!(parse_manifest("x\tyes\t-\t-\n")
            .unwrap_err()
            .contains("5 tab-separated"));
        assert!(parse_manifest(&format!("{}{}", row("yes"), row("no")))
            .unwrap_err()
            .contains("duplicate"));
        // A missing summary is a missing field: trailing whitespace is trimmed.
        assert!(parse_manifest("x\tyes\t-\t-\t \n")
            .unwrap_err()
            .contains("5 tab-separated"));
        assert_eq!(parse_manifest("# only a comment\n\n").unwrap(), []);
    }

    #[test]
    fn recommendation_follows_the_thresholds() {
        assert_eq!(recommend(2048, 8).profile, "minimal");
        assert_eq!(recommend(LOW_MEMORY_MIB, 8).profile, "minimal");
        assert_eq!(recommend(LOW_MEMORY_MIB + 1, 8).profile, "balanced");
        assert_eq!(recommend(16384, LOW_CORE_COUNT).profile, "minimal");
        assert_eq!(recommend(16384, LOW_CORE_COUNT + 1).profile, "balanced");
        // 8 GiB DDR4 with a 4-thread dual core, a common laptop: not minimal.
        assert_eq!(recommend(7800, 4).profile, "balanced");
        // Unknown memory must not push anyone into minimal.
        assert_eq!(recommend(0, 1).profile, "balanced");
    }

    #[test]
    fn full_visual_is_never_recommended() {
        for mib in [0, 1024, 4096, 8192, 65536] {
            for cores in [1, 2, 4, 32] {
                assert_ne!(recommend(mib, cores).profile, "visual");
            }
        }
    }

    #[test]
    fn recommendations_explain_themselves() {
        assert!(recommend(2048, 8).reason.contains("2048"));
        assert!(recommend(8192, 1).reason.contains("cores"));
    }
}
