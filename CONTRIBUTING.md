## Tracking Changes

All changes should be made via pull requests on GitHub.

When issuing a pull request, please add a summary of your changes to the
`CHANGELOG.md` file.

We follow the same syntax as [CocoaPods' `CHANGELOG.md`](https://github.com/CocoaPods/CocoaPods/blob/master/CHANGELOG.md):

1. One Markdown unnumbered list item describing the change.
2. 2 trailing spaces on the last line describing the change.
3. A list of Markdown hyperlinks to the change's contributors. One entry
   per line. Usually just one.
4. A list of Markdown hyperlinks to the issues the change addresses. One entry
   per line. Usually just one.
5. All `CHANGELOG.md` content is hard-wrapped at 80 characters.

## Updating libyaml

`Sources/CYaml` is a vendored copy of [libyaml](https://github.com/yaml/libyaml)
0.2.7 (tag `0.2.7`, commit `1ebd83d`), without `dumper.c` and `loader.c`, which
Yams doesn't use. Files match upstream except for these local changes:

* `include/yaml.h`: the standard library includes are above the `extern "C"`
  block, so that Yams can be imported with C++ interoperability enabled.
* `src/api.c`: `yaml_get_version_string` and `yaml_get_version` are removed,
  because they need version macros that upstream's build system defines.
* `src/api.c` and `src/scanner.c`: `#pragma clang diagnostic` lines silence
  `-Wshorten-64-to-32` warnings.

When updating, copy the upstream files, reapply these changes, and update this
section.

## Updating CI Jobs

CI jobs for the latest official Swift and Xcode releases should be kept
up to date based on the available Xcode versions that can be found
in the [actions/virtual-environments](https://github.com/actions/runner-images?tab=readme-ov-file#available-images)
repo.
