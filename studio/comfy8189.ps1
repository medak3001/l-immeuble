# 2e instance ComfyUI sur la 4070 Ti Super (port 8189), lancee hors de la session ssh via une tache planifiee
$py = 'C:\Users\MEDAK\ComfyUI-Installs\ComfyUI (1)\ComfyUI\.venv\Scripts\python.exe'
$dir = 'C:\Users\MEDAK\ComfyUI-Installs\ComfyUI (1)\ComfyUI'
$cfg = 'C:\Users\MEDAK\ComfyUI-Installs\ComfyUI (1)\ComfyUI\extra_model_paths.yaml'
$arg = "main.py --listen 127.0.0.1 --port 8189 --cuda-device 0 --output-directory D:\usine\studio\sortie --extra-model-paths-config `"$cfg`""
$a = New-ScheduledTaskAction -Execute $py -Argument $arg -WorkingDirectory $dir
Register-ScheduledTask -TaskName "Usine_ComfyUI_8189" -Action $a -User "MEDAK" -Force | Out-Null
Start-ScheduledTask -TaskName "Usine_ComfyUI_8189"
"lance 8189"
