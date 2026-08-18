@ECHO off
SETLOCAL ENABLEDELAYEDEXPANSION
cls

REM Work relative to this script instead of the directory it was called from, and print paths
REM relative to src so the output does not carry the local directory layout around.
PUSHD "%~dp0..\src" || EXIT /B 1
SET "BASE=%CD%\"

FOR /d /r . %%d in (bin,obj) DO (
	IF EXIST "%%d" (
		SET "REL=%%d"
		SET "REL=!REL:%BASE%=!"
		ECHO.Deleting: !REL!
		rd /s/q "%%d"
	)
)

ECHO.Publishing self contained for win-x64...
dotnet publish StundenlohnBerechner --nologo -v quiet -c Release -r win-x64 --self-contained true -o StundenlohnBerechner\bin\publish
IF ERRORLEVEL 1 (
	ECHO.Publish failed.
	POPD
	EXIT /B 1
)

ECHO.Deleting *.pdb files...
IF EXIST "StundenlohnBerechner\bin\publish\*.pdb" del /q "StundenlohnBerechner\bin\publish\*.pdb"

ECHO.Build successful. Press any key to exit.
POPD
pause
