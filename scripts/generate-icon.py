#!/usr/bin/env python3
"""
BlueControl App Icon Generator

Creates a modern, distinctive icon featuring:
- Bluetooth rune symbol
- Control ring aesthetic
- Gradient background matching macOS style
"""

import math
import os

try:
    from PIL import Image, ImageDraw
except ImportError:
    print("Installing Pillow...")
    os.system("pip3 install Pillow")
    from PIL import Image, ImageDraw


def create_icon(size):
    """Create BlueControl icon at specified size."""
    
    # Create image with transparency
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    center = size / 2
    
    # === Background: Rounded square with gradient effect ===
    corner_radius = size * 0.22  # macOS-style rounded corners
    padding = size * 0.02
    
    # Draw rounded rectangle background
    # Using a rich blue gradient effect (simulated with layers)
    
    # Outer glow/shadow (subtle)
    for i in range(3):
        offset = i * 0.5
        alpha = 30 - i * 10
        draw_rounded_rect(draw, 
            padding + offset, padding + offset, 
            size - padding - offset, size - padding - offset,
            corner_radius, (0, 60, 120, alpha))
    
    # Main background - deep blue gradient (top to bottom simulation)
    # Layer 1: Base color
    draw_rounded_rect(draw, padding, padding, size - padding, size - padding,
                      corner_radius, (30, 100, 200, 255))
    
    # Layer 2: Lighter top portion for gradient effect
    gradient_height = size * 0.5
    for y in range(int(gradient_height)):
        alpha = int(80 * (1 - y / gradient_height))
        x1 = padding + corner_radius * 0.3
        x2 = size - padding - corner_radius * 0.3
        draw.line([(x1, padding + y), (x2, padding + y)], 
                  fill=(255, 255, 255, alpha))
    
    # === Control Ring ===
    ring_radius = size * 0.32
    ring_width = size * 0.045
    ring_color = (255, 255, 255, 230)
    
    # Draw arc segments (control dial aesthetic)
    draw_arc_segment(draw, center, center, ring_radius, ring_width, 
                     45, 135, ring_color)
    draw_arc_segment(draw, center, center, ring_radius, ring_width,
                     225, 315, ring_color)
    
    # Small notches on the ring (like a dial)
    notch_angles = [90, 270]  # Top and bottom
    for angle in notch_angles:
        rad = math.radians(angle)
        nx = center + (ring_radius + ring_width) * math.cos(rad)
        ny = center - (ring_radius + ring_width) * math.sin(rad)
        notch_size = size * 0.025
        draw.ellipse([nx - notch_size, ny - notch_size, 
                      nx + notch_size, ny + notch_size],
                     fill=(255, 255, 255, 200))
    
    # === Bluetooth Rune Symbol ===
    bt_height = size * 0.38
    bt_width = size * 0.18
    bt_color = (255, 255, 255, 255)
    line_width = max(2, int(size * 0.04))
    
    # Coordinates for Bluetooth symbol
    top = center - bt_height / 2
    bottom = center + bt_height / 2
    left = center - bt_width / 2
    right = center + bt_width / 2
    mid_upper = center - bt_height * 0.15
    mid_lower = center + bt_height * 0.15
    
    # Draw Bluetooth rune
    # Vertical line
    draw.line([(center, top), (center, bottom)], fill=bt_color, width=line_width)
    
    # Top arrow: center-top -> right-mid-upper -> left-mid-lower
    draw.line([(center, top), (right, mid_upper)], fill=bt_color, width=line_width)
    draw.line([(right, mid_upper), (left, mid_lower)], fill=bt_color, width=line_width)
    
    # Bottom arrow: center-bottom -> right-mid-lower -> left-mid-upper  
    draw.line([(center, bottom), (right, mid_lower)], fill=bt_color, width=line_width)
    draw.line([(right, mid_lower), (left, mid_upper)], fill=bt_color, width=line_width)
    
    # === Subtle inner glow on symbol ===
    # (Makes it pop more)
    
    return img


def draw_rounded_rect(draw, x1, y1, x2, y2, radius, color):
    """Draw a rounded rectangle."""
    # Draw rectangles
    draw.rectangle([x1 + radius, y1, x2 - radius, y2], fill=color)
    draw.rectangle([x1, y1 + radius, x2, y2 - radius], fill=color)
    
    # Draw corners
    draw.ellipse([x1, y1, x1 + radius * 2, y1 + radius * 2], fill=color)
    draw.ellipse([x2 - radius * 2, y1, x2, y1 + radius * 2], fill=color)
    draw.ellipse([x1, y2 - radius * 2, x1 + radius * 2, y2], fill=color)
    draw.ellipse([x2 - radius * 2, y2 - radius * 2, x2, y2], fill=color)


def draw_arc_segment(draw, cx, cy, radius, width, start_angle, end_angle, color):
    """Draw an arc segment (thick arc)."""
    # Draw as series of small circles along the arc
    steps = max(20, int((end_angle - start_angle) / 2))
    for i in range(steps + 1):
        angle = math.radians(start_angle + (end_angle - start_angle) * i / steps)
        x = cx + radius * math.cos(angle)
        y = cy - radius * math.sin(angle)  # Negative because y increases downward
        half_width = width / 2
        draw.ellipse([x - half_width, y - half_width, 
                      x + half_width, y + half_width], fill=color)


def main():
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
    
    print(f"🎨 Generating BlueControl icons...")
    print(f"   Output: {output_dir}")
    print()
    
    os.makedirs(output_dir, exist_ok=True)
    
    generated_files = []
    for size, filename in sizes:
        filepath = os.path.join(output_dir, filename)
        icon = create_icon(size)
        icon.save(filepath, "PNG")
        generated_files.append(filename)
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
    print("✅ Icon generation complete!")
    print()
    print("   Rebuild the app to use the new icon:")
    print("   xcodebuild -scheme BlueControl -configuration Release clean build")


if __name__ == "__main__":
    main()
