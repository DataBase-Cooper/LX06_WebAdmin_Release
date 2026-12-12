#ifndef DB_WEB_TOOL_H
#define DB_WEB_TOOL_H

#include <stddef.h>

/* Pre-initialize libcurl handle once from the main thread before spawning workers. */
void db_web_tool_init(void);
int db_mcp_story_matches(const char *scripts, const char *text);

/* Execute a built-in web function call (get_weather / get_news / web_search).
 * Always writes a valid UTF-8 summary into out (NUL-terminated) and returns 0. */
int db_weather_query(const char *city, const char *day, char *out, size_t cap);

int db_web_tool_run(const char *name, const char *args_json, char *out, size_t cap);

/* Build Doubao Realtime API tools JSON array from configured MCP extensions list
 * (supports builtin:weather, builtin:news, and installed MCP scripts in /data/lx06/apps).
 * Returns number of tools registered (>=0), or -1 on buffer overflow. */
int db_mcp_build_tools_json(const char *mcp_scripts_json, char *out, size_t cap);

/* Execute a unified MCP tool call (built-in weather/news/search or local MCP script).
 * Writes UTF-8 summary into out, sets *end_dialog (1 if session should end after reply). */
int db_mcp_run_tool(const char *mcp_scripts_json, const char *name,
                    const char *args_json, char *out, size_t cap, int *end_dialog);

int db_mcp_run_spoken_tool(const char *mcp_scripts_json, const char *name,
                          const char *args_json, const char *utterance,
                          char *out, size_t cap, int *end_dialog);

/* Format a short user-facing Chinese description for Web88 logs (e.g. "天气：深圳"). */
void db_web_tool_describe(const char *name, const char *args_json, char *out, size_t cap);

#endif
