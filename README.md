# ReStarter64

Нативный лаунчер EIRebuild64 для Windows x64. Запускает движок с выбранным модом. Настройки рендера, локализация, фон, иконка и лицензии входят в EXE.

Из PowerShell 7.6.10 или новее запустите `./build.ps1 -OutputPath <каталог>`. Сценарий вызывает MSBuild напрямую с MSVC
v143 и установленным Windows SDK 10.0. Результат — ReStarter64.exe и ReStarter64.pdb.

Исходники интерфейса и работы с профилями лежат в native, схема настроек F10 — в native/schema.cpp, встраиваемые файлы — в native/resources.
