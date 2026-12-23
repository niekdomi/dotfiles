# Yazi plugin patches

Fixes for yazi 26.x that upstream doesn't have yet:

- `searchjump.patch`: replaces the removed `ya.mgr_emit` with `ya.emit`
- `bookmarks.patch`: renames the `ya.input` option `position` to `pos`

Reapply them after `ya pkg upgrade` or `ya pkg install`, which overwrite the plugin files.

## Apply

```sh
cd ~/.config/yazi/plugins
chmod u+w searchjump.yazi/main.lua bookmarks.yazi/main.lua
patch -p1 -N < ../patches/searchjump.patch
patch -p1 -N < ../patches/bookmarks.patch
chmod a-w searchjump.yazi/main.lua bookmarks.yazi/main.lua
```

`-N` skips a patch that is already applied. Restart yazi afterwards.

## Check

```sh
grep -c mgr_emit ~/.config/yazi/plugins/searchjump.yazi/main.lua   # should print 0
```

If a patch fails, upstream has changed that file. See whether it already includes the fix before editing it yourself.
