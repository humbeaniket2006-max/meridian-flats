# The Mac disk image. .github/workflows/mac.yml builds it with: dmgbuild -s pack/mac.py "Meridian Flats" build/MeridianFlats-Mac.dmg
app = 'build/Meridian Flats.app'
files = [app]; symlinks = {'Applications': '/Applications'}; icon = app + '/Contents/Resources/icon.icns'; format = 'ULFO'; filesystem = 'HFS+'
background = 'pack/mac.png'; window_rect = ((200, 160), (660, 448)); icon_size = 128; text_size = 14; default_view = 'icon-view'; show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
icon_locations = {'Meridian Flats.app': (170, 205), 'Applications': (490, 205)}
