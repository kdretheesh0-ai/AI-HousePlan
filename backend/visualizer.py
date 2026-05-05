import os
import sys
import json
import time
from google import genai
from google.genai import types
from dotenv import load_dotenv

load_dotenv(override=True)

# This script generates a high-fidelity 3D visualization prompt based on the 2D plan.
# It identifies room layouts and materials to help create the "Premium 3D Design" look.

def generate_3d_visual(image_path):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return {"error": "No API key found"}

    try:
        client = genai.Client(api_key=api_key)
        
        with open(image_path, 'rb') as f:
            image_bytes = f.read()

        # Analyze the 2D plan to create a photorealistic 3D description
        prompt = """Analyze this 2D floor plan and write a highly detailed, 
        photorealistic architectural visualization prompt for an image generator. 
        Describe the materials (oak wood floors, marble countertops), 
        lighting (warm sunset light through large windows), 
        and the modern furniture layout. 
        Focus on creating a 'premium' and 'stunning' 3D isometric cutaway view.
        
        Include:
        1. 3D Isometric cutaway perspective.
        2. Three wide granite entrance steps leading to a premium wood door.
        3. Clear room layouts matching the uploaded image.
        4. Photorealistic lighting and 8k architectural textures.
        
        Return the result as a single descriptive paragraph."""

        response = client.models.generate_content(
            model='gemini-2.0-flash',
            contents=[
                prompt,
                types.Part.from_bytes(data=image_bytes, mime_type='image/png')
            ]
        )

        visual_prompt = response.text.strip()
        
        return {
            "status": "success",
            "ai_visual_prompt": visual_prompt,
            "style": "Premium Modern Isometric",
            "suggested_steps": "Pass this prompt to an image generation API (like Imagen or DALL-E) to get the photorealistic render."
        }

    except Exception as e:
        return {"error": str(e)}

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(json.dumps({"error": "No image path"}))
        sys.exit(1)

    result = generate_3d_visual(sys.argv[1])
    print(json.dumps(result))
