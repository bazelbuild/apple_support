"""Reproducibility metadata for `http_dmg` repositories."""

load("@bazel_tools//tools/build_defs/repo:utils.bzl", "update_attrs")

def http_dmg_repo_metadata(repository_ctx, attr_names, download_integrity):
    """Returns what an `http_dmg` repository reports about its reproducibility.

    A repository pinned by `sha256` or `integrity` is reproducible, which lets
    Bazel share one copy of it through the repository contents cache instead of
    extracting the image again in every output base. An unpinned repository
    records the integrity of the download so the user can pin it.

    Args:
        repository_ctx (repository_ctx): The rule's repository context.
        attr_names (list): The names of every attribute of the rule.
        download_integrity (str): The integrity of the downloaded image.

    Returns:
        The rule implementation's return value.
    """
    pinned = repository_ctx.attr.sha256 or repository_ctx.attr.integrity

    # TODO: Delete the fallback once we drop 7.x
    if not hasattr(repository_ctx, "repo_metadata"):
        if pinned:
            return None
        return update_attrs(repository_ctx.attr, attr_names, {"integrity": download_integrity})

    if pinned:
        return repository_ctx.repo_metadata(reproducible = True)
    return repository_ctx.repo_metadata(
        attrs_for_reproducibility = update_attrs(
            repository_ctx.attr,
            attr_names,
            {"integrity": download_integrity},
        ),
    )
