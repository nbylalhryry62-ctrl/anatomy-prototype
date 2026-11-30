from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
s=s.replace('<application', '<application', 1).replace('</application>', '<meta-data android:name="io.flutter.embedding.android.EnableFlutterGPU" android:value="true" /></application>')
s=s.replace('android:label="anatomy_prototype"', 'android:label="Anatomy"')
p.write_text(s)
