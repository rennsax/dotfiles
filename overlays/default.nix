{
  nix-vscode-extensions,
  pi-agent,
  ...
}:
[
  (final: prev: {
    sarasa-term-sc-nerd = prev.callPackage ./sarasa-term-sc-nerd.nix { };
    gnu-coding-standards = prev.callPackage ./gnu-coding-standards.nix { };
    macos-trash = prev.callPackage ./macos-trash.nix { };
    hammerspoon-macos = prev.callPackage ./hammerspoon.nix { };
    osx-org-protocol-client = prev.callPackage ./pkgs/osx-org-protocol-client { };
  })
  nix-vscode-extensions.overlays.default
  pi-agent.overlays.default
]
