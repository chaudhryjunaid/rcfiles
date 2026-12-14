"""Unit tests for the app-manifest logic (matching rows to what's installed,
merging new rows, reading and writing the CSVs).

Run by manifests.bats:  python3 -I manifests_test.py <manifests.py> <checkout>
"""
import importlib.util
import os
import sys
import tempfile
import unittest

MODULE_PATH, CHECKOUT = sys.argv[1], sys.argv[2]
spec = importlib.util.spec_from_file_location("manifests", MODULE_PATH)
manifests = importlib.util.module_from_spec(spec)
spec.loader.exec_module(manifests)


class FakeMachine:
    """A machine with only kitty installed as a package."""

    def __init__(self):
        self.distro = "ubuntu"
        self.packages = {"kitty"}
        self.snaps = {}
        self.flatpaks = {}
        self.extensions = []
        self.names = set()

    def origins(self, pkgs):
        return {}


def row(name, kind="GUI", **fields):
    base = {"category": "Test", "name": name, "homepage": "https://example.com",
            "description": "", "install": "", "ubuntu": "", "fedora": "", "_kind": kind}
    return {**base, **fields}


def cand(name, kind="GUI", pkgs=(), cmds=()):
    return {**row(name, kind), "_pkgs": list(pkgs), "_cmds": list(cmds), "_source": "test"}


class Text(unittest.TestCase):
    def test_norm_keeps_only_letters_and_digits(self):
        self.assertEqual(manifests.norm("Sublime Text"), "sublimetext")
        self.assertEqual(manifests.norm("VS-Code 2"), "vscode2")

    def test_tidy_is_one_line_without_a_period_and_lowercase_first_word(self):
        self.assertEqual(manifests.tidy("A text\n editor."), "a text editor")
        self.assertEqual(manifests.tidy("Terminal emulator"), "terminal emulator")

    def test_tidy_leaves_acronyms_and_handles_nothing(self):
        self.assertEqual(manifests.tidy("GNOME Shell extension."), "GNOME Shell extension")
        self.assertEqual(manifests.tidy(None), "")


class Rows(unittest.TestCase):
    def test_packages_come_from_both_distro_columns(self):
        r = row("pip", ubuntu="python3-pip python3-venv", fedora="python3-pip")
        self.assertEqual(manifests.row_packages(r), {"python3-pip", "python3-venv"})

    def test_packages_come_from_a_vendor_repo_install_column(self):
        r = row("Docker", install="apt, from Docker's repo: docker-ce docker-ce-cli")
        self.assertEqual(manifests.row_packages(r), {"docker-ce", "docker-ce-cli"})
        r = row("MongoDB Shell", install=".deb from the homepage: mongodb-mongosh")
        self.assertEqual(manifests.row_packages(r), {"mongodb-mongosh"})

    def test_a_snap_install_column_names_no_packages(self):
        self.assertEqual(manifests.row_packages(row("Ghostty", install="snap: ghostty --classic")), set())

    def test_install_column_kinds(self):
        self.assertEqual(manifests.row_install(row("Ghostty", install="snap: ghostty --classic")),
                         ("snap", "ghostty --classic"))
        self.assertEqual(manifests.row_install(row("GIMP", install="flatpak: org.gimp.GIMP")),
                         ("flatpak", "org.gimp.GIMP"))
        self.assertEqual(manifests.row_install(row("kitty", install="apt: kitty")), (None, ""))

    def test_a_note_after_a_semicolon_is_not_part_of_the_name(self):
        r = row("Ghostty", install="snap: ghostty --classic; on Fedora, dnf from a COPR")
        self.assertEqual(manifests.row_install(r), ("snap", "ghostty --classic"))

    def test_commands_are_the_name_and_a_trailing_command_in_the_description(self):
        r = row("Claude Code", "CLI", description="Anthropic's coding agent, claude")
        self.assertEqual(manifests.row_commands(r), {"claude-code", "claudecode", "claude"})
        self.assertIn("mongosh", manifests.row_commands(row("MongoDB Shell", "CLI", description="mongosh")))

    def test_an_ordinary_description_adds_no_command(self):
        r = row("kitty", description="terminal emulator")
        self.assertEqual(manifests.row_commands(r), {"kitty"})


class Match(unittest.TestCase):
    def setUp(self):
        self.kitty = row("kitty", ubuntu="kitty", fedora="kitty")
        self.ghostty = row("Ghostty", install="snap: ghostty --classic")
        self.claude = row("Claude Code", "CLI", description="Anthropic's coding agent, claude")
        self.chrome = row("Google Chrome")
        self.absent = row("Zzz Not Installed Anywhere")
        self.rows = [self.kitty, self.ghostty, self.claude, self.chrome, self.absent]

    def match(self, *cands):
        return manifests.match(self.rows, list(cands), FakeMachine())

    def test_a_candidate_matches_by_package_name_command_or_similar_gui_name(self):
        by_pkg = cand("Kitty Terminal", pkgs=["kitty"])
        by_name = cand("ghostty")
        by_cmd = cand("claude", "CLI", cmds=["claude"])
        fuzzy = cand("Google Chrome Beta")
        found, uncovered, covers = self.match(by_pkg, by_name, by_cmd, fuzzy)
        self.assertEqual(uncovered, [])
        self.assertEqual([r["name"] for r in found], ["kitty", "Ghostty", "Claude Code", "Google Chrome"])
        self.assertIs(covers[id(self.kitty)], by_pkg)
        self.assertIs(covers[id(self.chrome)], fuzzy)

    def test_a_candidate_no_row_covers_is_reported(self):
        new = cand("Something New", pkgs=["something-new"])
        _, uncovered, _ = self.match(new)
        self.assertEqual(uncovered, [new])

    def test_a_row_is_found_by_its_installed_packages_alone(self):
        found, _, _ = self.match()
        self.assertIn(self.kitty, found)
        self.assertNotIn(self.absent, found)

    def test_a_cli_candidate_is_not_matched_by_a_similar_name(self):
        _, uncovered, _ = self.match(cand("google-chrome-helper-tool", "CLI"))
        self.assertEqual(len(uncovered), 1)


class Merge(unittest.TestCase):
    def test_new_rows_follow_their_category_and_new_categories_go_last(self):
        rows = [row("a1", category="A"), row("b1", category="B")]
        new = [row("u", category=manifests.UNCATEGORIZED), row("z", category="Zed"),
               row("a3", category="A"), row("A2", category="A")]
        out = manifests.merge(rows, new)
        self.assertEqual([r["name"] for r in out], ["a1", "A2", "a3", "b1", "z", "u"])


class Files(unittest.TestCase):
    def test_reading_and_writing_a_committed_manifest_changes_nothing(self):
        for name, kind, columns in (("gui-apps.manifest.csv", "GUI", manifests.GUI_COLUMNS),
                                    ("cli-apps.manifest.csv", "CLI", manifests.CLI_COLUMNS)):
            path = os.path.join(CHECKOUT, name)
            rows = manifests.load(path, kind)
            self.assertTrue(rows)
            self.assertTrue(all(r["_kind"] == kind for r in rows))
            with tempfile.TemporaryDirectory() as tmp:
                out = os.path.join(tmp, name)
                manifests.write(out, columns, rows)
                with open(path, encoding="utf-8") as a, open(out, encoding="utf-8") as b:
                    self.assertEqual(a.read(), b.read(), name)

    def test_the_package_list_is_read_per_distro(self):
        path = os.path.join(CHECKOUT, "lib", "packages.txt")
        ubuntu = manifests.read_packages(path, "ubuntu")
        fedora = manifests.read_packages(path, "fedora")
        self.assertIn("zsh", ubuntu & fedora)
        self.assertIn("build-essential", ubuntu - fedora)
        self.assertIn("gcc", fedora - ubuntu)
        self.assertFalse({p for p in ubuntu | fedora if ":" in p or "#" in p})


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0]])
