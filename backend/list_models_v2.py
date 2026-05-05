import google.generativeai as genai
import os

# Manual ENV reading since python-dotenv is missing
try:
    with open(".env", "r") as f:
        for line in f:
            if "GEMINI_API_KEY=" in line:
                api_key = line.split("=")[1].strip()
                break
except:
    api_key = None

if api_key:
    genai.configure(api_key=api_key)
    try:
        print("Listing available models...")
        for m in genai.list_models():
            print(f"Name: {m.name}, Methods: {m.supported_generation_methods}")
    except Exception as e:
        print(f"Error: {e}")
else:
    print("API key not found")
