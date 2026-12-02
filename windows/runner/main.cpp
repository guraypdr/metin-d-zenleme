#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1360, 860);

  // Küçük ekranlarda (ör. 1366x768 @ %125 ölçek) pencere ekran dışına
  // taşmasın: istenen boyutu çalışma alanına sığdır.
  RECT work_area;
  if (::SystemParametersInfo(SPI_GETWORKAREA, 0, &work_area, 0)) {
    HDC screen = ::GetDC(nullptr);
    const int dpi = screen ? ::GetDeviceCaps(screen, LOGPIXELSX) : 96;
    if (screen) {
      ::ReleaseDC(nullptr, screen);
    }
    const double scale = (dpi > 0 ? dpi : 96) / 96.0;
    const int available_width =
        static_cast<int>((work_area.right - work_area.left) / scale) - 24;
    const int available_height =
        static_cast<int>((work_area.bottom - work_area.top) / scale) - 24;
    if (static_cast<int>(size.width) > available_width) {
      size.width = available_width < 960 ? 960 : available_width;
    }
    if (static_cast<int>(size.height) > available_height) {
      size.height = available_height < 640 ? 640 : available_height;
    }
  }

  if (!window.Create(L"Tutanak St\u00FCdyosu", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
