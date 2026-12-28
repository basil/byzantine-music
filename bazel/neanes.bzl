"""Downloads a pinned release of Neanes, and renders scores with it."""

# (os, arch) -> (release, file, SHA-256). Renovate keeps these up to date: see renovate.json.
_FILES = {
    ("linux", "x86_64"): ("v0.5.61", "Neanes-%s.AppImage", "e4d3009c386686e9294f44cd783c16ccce7154b00e6888bf3495daf230cadc80"),
    ("linux", "aarch64"): ("v0.5.61", "Neanes-%s-arm64.AppImage", "0ec658c5c21effa8bf73b185cf7423e7a87b3c599abebeba007785119582307f"),
    ("macos", "aarch64"): ("v0.5.61", "Neanes-%s-arm64-mac.zip", "c41f3b22b2951e09525df7a29b3dc131788bbe37d78fbf321cf1ed483e716737"),
    ("macos", "x86_64"): ("v0.5.61", "Neanes-%s-mac.zip", "aeaf7311c32a958101bc74ff09da6b587f54ae8336ac32f51e49c91a2a297842"),
}

def _neanes_impl(rctx):
    os = "macos" if rctx.os.name.startswith("mac") else rctx.os.name
    arch = {"amd64": "x86_64", "arm64": "aarch64"}.get(rctx.os.arch, rctx.os.arch)
    if (os, arch) not in _FILES:
        fail("Neanes has no build for %s on %s" % (os, arch))
    release, file, sha256 = _FILES[(os, arch)]
    file = file % release.removeprefix("v")
    rctx.download(
        "https://github.com/neanes/neanes/releases/download/%s/%s" % (release, file),
        output = file,
        sha256 = sha256,
        executable = True,
    )

    # Bazel's own unzip doesn't keep the symlinks in a Mac app.
    if os == "macos":
        command = ["ditto", "-xk", file, "."]
        program = "Neanes.app/Contents/MacOS/Neanes"
    else:
        command = ["./" + file, "--appimage-extract"]
        program = "squashfs-root/neanes"
    result = rctx.execute(command)
    if result.return_code:
        fail("Couldn't unpack %s: %s" % (file, result.stderr))
    rctx.delete(file)
    if not rctx.path(program).exists:
        fail("No %s in %s" % (program, file))

    # Scores depend on this file only. The app next to it is never changed: a new version
    # changes the contents of this file, and so renders everything again.
    rctx.file("neanes", "#!/bin/sh\n# %s %s\nexec '%s' \"$@\"\n" % (release, sha256, rctx.path(program)))
    rctx.file("BUILD.bazel", 'exports_files(["neanes"], visibility = ["//visibility:public"])\n')

neanes = repository_rule(implementation = _neanes_impl)

def _score_pdfs_impl(ctx):
    # By hash, so that adding a score changes only one batch.
    batches = {}
    for src in ctx.files.srcs:
        batches.setdefault(hash(src.short_path) % ctx.attr.batches, []).append(src)

    pdfs = []
    for srcs in batches.values():
        args = ctx.actions.args()
        args.add(ctx.file._neanes)
        outputs = []
        for src in srcs:
            pdf = ctx.actions.declare_file(src.short_path.removesuffix(".byzx") + ".pdf")
            args.add_all([src, pdf])
            outputs.append(pdf)
        ctx.actions.run(
            outputs = outputs,
            inputs = srcs,
            executable = ctx.executable._render,
            tools = [ctx.file._neanes],
            arguments = [args],
            # What .bazelrc passes on.
            use_default_shell_env = True,
            mnemonic = "Neanes",
            progress_message = "Rendering %d scores, such as %s" % (len(srcs), srcs[0].short_path),
        )
        pdfs.extend(outputs)
    return DefaultInfo(files = depset(pdfs))

score_pdfs = rule(
    doc = "Makes a PDF of each score.",
    implementation = _score_pdfs_impl,
    attrs = {
        "srcs": attr.label_list(allow_files = [".byzx"]),
        "batches": attr.int(
            doc = "How many times to start Neanes. Fewer is faster for a full build, but changing " +
                  "a score renders its whole batch again.",
            default = 1,
        ),
        "_neanes": attr.label(default = "@neanes//:neanes", allow_single_file = True),
        "_render": attr.label(
            default = "//bazel:render.sh",
            allow_single_file = True,
            executable = True,
            cfg = "exec",
        ),
    },
)
