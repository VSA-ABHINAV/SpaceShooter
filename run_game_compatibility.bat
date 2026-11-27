@echo off
:: ============================================================================
:: Space Shooter - Run Main Game (Compatibility Renderer)
:: Launches the project's configured main scene using the OpenGL Compatibility renderer
:: ============================================================================

call "%~dp0run_game.bat" --rendering-method gl_compatibility %*
