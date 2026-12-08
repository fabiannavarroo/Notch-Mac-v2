import os

# Ajustes de dmgbuild para el instalador de NotchMac.
# Variables de entorno exportadas por create_dmg.sh:
#  - DMG_APP_PATH: ruta al .app que se mete en el DMG
#  - DMG_VOLUME_NAME: nombre del volumen montado
#  - DMG_BACKGROUND: imagen de fondo (TIFF con 1x + 2x)
#  - DMG_VOLUME_ICON: .icns para el icono del volumen

HERE = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.getcwd()
APP_PATH = os.environ.get('DMG_APP_PATH')
VOLUME_NAME = os.environ.get('DMG_VOLUME_NAME', 'NotchMac')
BACKGROUND = os.environ.get('DMG_BACKGROUND') or os.path.join(HERE, '.background', 'background.tiff')
VOLUME_ICON = os.environ.get('DMG_VOLUME_ICON', '')

volume_name = VOLUME_NAME
format = 'UDZO'
compression_level = 9
filesystem = 'HFS+'

files = [APP_PATH] if APP_PATH else []
symlinks = {'Aplicaciones': '/Applications'}

background = BACKGROUND

# El fondo mide 660×380 pt (make-background.swift). La ventana es ~90 pt más alta
# para dejar sitio a la barra de título y, si el usuario las tiene activadas en
# Finder, a las barras de ruta y de estado (macOS reciente ignora show_pathbar).
window_rect = ((200, 120), (660, 470))
default_view = 'icon-view'
icon_size = 112
text_size = 13
arrange_by = None
show_icon_preview = False

app_basename = os.path.basename(APP_PATH) if APP_PATH else 'NotchMac.app'
icon_locations = {
    app_basename: (150, 175),
    'Aplicaciones': (510, 175),
    # Ficheros ocultos fuera de la vista (por si el usuario muestra los ocultos).
    '.background.tiff': (150, 900),
    '.background': (150, 900),
    '.VolumeIcon.icns': (330, 900),
    '.fseventsd': (510, 900),
}

show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False

if VOLUME_ICON and os.path.exists(VOLUME_ICON):
    icon = VOLUME_ICON
