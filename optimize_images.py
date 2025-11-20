import os
from PIL import Image

def optimize_images(directory, max_size=(1000, 1000), quality=65):
    total_saved = 0
    for root, dirs, files in os.walk(directory):
        for file in files:
            if file.lower().endswith(('.jpg', '.jpeg', '.png')):
                filepath = os.path.join(root, file)
                try:
                    with Image.open(filepath) as img:
                        original_size = os.path.getsize(filepath)
                        
                        # Resize if too big
                        if img.width > max_size[0] or img.height > max_size[1]:
                            img.thumbnail(max_size, Image.Resampling.LANCZOS)
                        
                        # Save optimized
                        img.save(filepath, optimize=True, quality=quality)
                        
                        new_size = os.path.getsize(filepath)
                        saved = original_size - new_size
                        total_saved += saved
                        print(f"Optimized {file}: {original_size/1024:.1f}KB -> {new_size/1024:.1f}KB (Saved {saved/1024:.1f}KB)")
                except Exception as e:
                    print(f"Error optimizing {file}: {e}")

    print(f"\nTotal space saved: {total_saved / (1024*1024):.2f} MB")

if __name__ == "__main__":
    print("Optimizing images in 'images' folder...")
    optimize_images("images")
