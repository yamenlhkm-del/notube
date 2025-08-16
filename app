# app.py
from flask import Flask, render_template, request, jsonify, send_file
import os
import yt_dlp
import uuid
import re

app = Flask(__name__)
app.config['UPLOAD_FOLDER'] = 'downloads'
os.makedirs(app.config['UPLOAD_FOLDER'], exist_ok=True)

def sanitize_filename(title):
    """Remove invalid characters from filename"""
    return re.sub(r'[\\/*?:"<>|]', "", title)

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/convert', methods=['POST'])
def convert():
    url = request.form.get('youtube_url')
    
    # Validate URL
    if not url or not re.match(r'^(https?\:\/\/)?(www\.)?(youtube\.com|youtu\.be)\/.+$', url):
        return jsonify({'status': 'error', 'message': 'Please enter a valid YouTube URL'})
    
    try:
        ydl_opts = {
            'format': 'bestaudio/best',
            'postprocessors': [{
                'key': 'FFmpegExtractAudio',
                'preferredcodec': 'mp3',
                'preferredquality': '192',
            }],
            'outtmpl': os.path.join(app.config['UPLOAD_FOLDER'], '%(title)s.%(ext)s'),
            'quiet': True
        }

        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            info = ydl.extract_info(url, download=True)
            filename = ydl.prepare_filename(info)
            mp3_filename = filename.replace('.webm', '.mp3').replace('.m4a', '.mp3')
            safe_filename = sanitize_filename(os.path.basename(mp3_filename))
            new_path = os.path.join(app.config['UPLOAD_FOLDER'], safe_filename)
            os.rename(mp3_filename, new_path)

        return jsonify({
            'status': 'success',
            'filename': safe_filename,
            'title': info.get('title', 'audio')
        })

    except Exception as e:
        return jsonify({'status': 'error', 'message': str(e)})

@app.route('/download/<filename>')
def download(filename):
    path = os.path.join(app.config['UPLOAD_FOLDER'], filename)
    if os.path.exists(path):
        return send_file(path, as_attachment=True)
    return jsonify({'status': 'error', 'message': 'File not found'})

if __name__ == '__main__':
    app.run(debug=True)
