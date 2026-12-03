{
  pkgs,
  ...
}:

{
  programs.thunderbird = {
    enable = true;
    package = pkgs.thunderbird-latest.expandJail (
      combinators: with combinators; [
        (readwrite (noescape "~/.thunderbird"))
      ]
    );
    profiles.nico = {
      isDefault = true;
      settings = {
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "mail.server.default.check_all_folders_for_new" = true;
        "mail.spam.markAsReadOnSpam" = false;
        "mailnews.default_news_sort_order" = 2;
        "mailnews.default_sort_order" = 2;
        "mailnews.default_news_view_flags" = 1;
        "mailnews.default_view_flags" = 1;
        "mailnews.start_page.url" = "https://nlintn.de";
        "mail.shell.checkDefaultClient" = false;
        "browser.display.use_system_colors" = true;

        # force xdg portal
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        "widget.use-xdg-desktop-portal.location" = 1;
        "widget.use-xdg-desktop-portal.mime-handler" = 1;
        "widget.use-xdg-desktop-portal.open-uri" = 1;
        "widget.use-xdg-desktop-portal.settings" = 1;

        # native messaging and notifications not working with desktop portal
        "widget.use-xdg-desktop-portal.native-messaging" = 0;
        "widget.use-xdg-desktop-portal.native-messaging-proxy" = 0;
        "widget.use-xdg-desktop-portal.notification" = 0;
      };
      withExternalGnupg = true;
    };
  };
}
