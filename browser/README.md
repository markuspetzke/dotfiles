# browser

- `ublock-filters.txt`: my uBlock Origin filters (hide YouTube feed/Shorts, Reddit sidebars,
  Instagram reels, ...). They are locked in Helium through a policy that `bin/ublock-policy`
  builds from this file: uBlock rewrites "My filters", the selected lists and the trusted sites
  at every browser start, the dashboard is locked and the popup has no power button. To change
  a filter, edit this file and install the policy again (then restart Helium completely):

  ```sh
  ublock-policy | sudo install -Dm644 /dev/stdin /etc/chromium/policies/managed/ublock.json
  ```

  `ublock-policy --check` tells whether the installed policy matches the file.
