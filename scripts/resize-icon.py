#!/usr/bin/env python3
"""
Resize a source icon to all required macOS app icon sizes.
Usage: python3 resize-icon.py <source-image>
"""

import os
import sys

try:
    from PIL import Image
except ImportError:
    print("Installing Pillow...")
    os.system("pip3 install Pillow")
    from PIL import Image


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 resize-icon.py <source-image>")
        print("Example: python3 resize-icon.py ~/Downloads/icon.png")
        sys.exit(1)
    
    source_path = os.path.expanduser(sys.argv[1])
    
    if not os.path.exists(source_path):
        print(f"❌ Error: File not found: {source_path}")
        sys.exit(1)
    
    # Required sizes for macOS app icon
    sizes = [
        (16, "icon_16x16.png"),
        (32, "icon_16x16@2x.png"),
        (32, "icon_32x32.png"),
        (64, "icon_32x32@2x.png"),
        (128, "icon_128x128.png"),
        (256, "icon_128x128@2x.png"),
        (256, "icon_256x256.png"),
        (512, "icon_256x256@2x.png"),
        (512, "icon_512x512.png"),
        (1024, "icon_512x512@2x.png"),
    ]
    
    # Output directory
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_dir = os.path.dirname(script_dir)
    output_dir = os.path.join(project_dir, "BlueControl", "Assets.xcassets", "AppIcon.appiconset")
    
    print(f"🎨 Resizing icon for BlueControl...")
    print(f"   Source: {source_path}")
    print(f"   Output: {output_dir}")
    print()
    
    # Open source image
    source = Image.open(source_path)
    
    # Convert to RGBA if needed
    if source.mode != 'RGBA':
        source = source.convert('RGBA')
    
    print(f"   Source size: {source.width}x{source.height}")
    print()
    
    os.makedirs(output_dir, exist_ok=True)
    
    for size, filename in sizes:
        filepath = os.path.join(output_dir, filename)
        # Use LANCZOS for high-quality downscaling
        resized = source.resize((size, size), Image.LANCZOS)
        resized.save(filepath, "PNG")
        print(f"   ✓ {filename} ({size}x{size})")
    
    # Update Contents.json
    contents_json = {
        "images": [
            {"filename": "icon_16x16.png", "idiom": "mac", "scale": "1x", "size": "16x16"},
            {"filename": "icon_16x16@2x.png", "idiom": "mac", "scale": "2x", "size": "16x16"},
            {"filename": "icon_32x32.png", "idiom": "mac", "scale": "1x", "size": "32x32"},
            {"filename": "icon_32x32@2x.png", "idiom": "mac", "scale": "2x", "size": "32x32"},
            {"filename": "icon_128x128.png", "idiom": "mac", "scale": "1x", "size": "128x128"},
            {"filename": "icon_128x128@2x.png", "idiom": "mac", "scale": "2x", "size": "128x128"},
            {"filename": "icon_256x256.png", "idiom": "mac", "scale": "1x", "size": "256x256"},
            {"filename": "icon_256x256@2x.png", "idiom": "mac", "scale": "2x", "size": "256x256"},
            {"filename": "icon_512x512.png", "idiom": "mac", "scale": "1x", "size": "512x512"},
            {"filename": "icon_512x512@2x.png", "idiom": "mac", "scale": "2x", "size": "512x512"},
        ],
        "info": {"author": "xcode", "version": 1}
    }
    
    import json
    contents_path = os.path.join(output_dir, "Contents.json")
    with open(contents_path, 'w') as f:
        json.dump(contents_json, f, indent=2)
    
    print()
    print("✅ Icon resizing complete!")
    print()
    print("   Next: Rebuild the app and DMG")


if __name__ == "__main__":
    main()
