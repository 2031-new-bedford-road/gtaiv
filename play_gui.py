#!/usr/bin/env python3
"""File-picker launcher for GTA IV on the Web.

Select your own Xbox 360 disc image and Title Update 8, then hand their paths
to the existing play.py launcher. The large files stay on this computer.
"""
import os
import subprocess
import sys
import tkinter as tk
from tkinter import filedialog, messagebox

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    root = tk.Tk()
    root.withdraw()
    root.attributes("-topmost", True)

    disc = filedialog.askopenfilename(
        parent=root,
        title="Select your GTA IV Xbox 360 disc image",
        filetypes=[("Xbox 360 disc image", "*.iso"), ("All files", "*.*")]
    )
    if not disc:
        root.destroy()
        return

    update = filedialog.askopenfilename(
        parent=root,
        title="Select GTA IV Title Update 8",
        filetypes=[("Title Update 8", "TU_1A581VI_000000K000000.0000000000205"),
                   ("All files", "*.*")]
    )
    if not update:
        root.destroy()
        return

    if not os.path.isfile(os.path.join(HERE, "play.py")):
        messagebox.showerror("Launcher missing", "play.py must be in the same folder as this launcher.", parent=root)
        root.destroy()
        return

    root.destroy()
    # Reuse the project's validated launcher and local range-serving HTTP server.
    subprocess.Popen([sys.executable, os.path.join(HERE, "play.py"), disc, update],
                     cwd=HERE, creationflags=getattr(subprocess, "CREATE_NEW_CONSOLE", 0))


if __name__ == "__main__":
    main()
