{ pkgs, ... }: {
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    source-code-pro
    pretendard
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
  ];
}
