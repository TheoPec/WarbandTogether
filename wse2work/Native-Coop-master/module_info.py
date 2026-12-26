
import os

# Point export_dir to the folder you will be keeping your module
# Make sure you use forward slashes (/) and NOT backward slashes (\)
export_dir = os.environ.get(
    "COOP_EXPORT_DIR",
    "F:/SteamLibrary/steamapps/common/MountBlade Warband/Modules/NativeCoop/",
)
