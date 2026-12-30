# Byzantine Music

This repository contains Byzantine musical settings of Orthodox Christian liturgical texts.
The musical settings are typeset with [Neanes](https://neanes.github.io/neanes/).

## License

Unless otherwise noted, the translations are copyright © Holy Transfiguration Monastery, Brookline, MA, used by permission. All rights reserved.
These texts may not be further reproduced without the prior written authorization of Holy Transfiguration Monastery.

The musical settings are copyright © [Basil Crow](https://basilcrow.com), under a [Creative Commons BY-NC-ND 4.0](http://creativecommons.org/licenses/by-nc-nd/4.0/?ref=chooser-v1) license.

## Building

The PDFs are built with [Bazel](https://bazel.build).
To install it, get [Bazelisk](https://github.com/bazelbuild/bazelisk#installation), which downloads the right version of Bazel by itself:

- On Linux, download `bazelisk-linux-amd64` (or `-arm64`) from its [latest release](https://github.com/bazelbuild/bazelisk/releases/latest), make it executable, and save it as `bazel` in a folder on your `PATH`.
- On a Mac, run `brew install bazelisk`.

Install the fonts that the scores use, and on Linux also Xvfb (`sudo apt-get install xvfb`), then run:

```sh
bazel build //:pdfs
```

This downloads Neanes, with [rules_neanes](https://github.com/phaedon/rules_neanes), and puts the PDFs in `bazel-bin/`, in the same folders as the scores.
After a change, it only renders the scores that changed, and the others in their batch.
Bazel doesn't notice when the installed fonts change: run `bazel clean` after changing them.

## Contributing

To propose and collaborate on changes to this repository, create a pull request.

In order to be able to enforce the CC BY-NC-ND 4.0 license most effectively,
we require that the author of each pull request explicitly waive copyright and related rights
and acknowledge that Basil Crow is assigned the copyright to use and modify the contribution under the CC BY-NC-ND 4.0 license in perpetuity.
