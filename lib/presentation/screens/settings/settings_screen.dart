import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/department_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/hebrew_scaffold.dart';

/// Settings screen with theme toggle and other app settings
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = ref.watch(isDarkModeProvider);
    final departmentsAsync = ref.watch(departmentsProvider);

    String? departmentName;
    if (currentUser?.departmentId != null) {
      departmentName = departmentsAsync.maybeWhen(
        data: (departments) {
          for (final department in departments) {
            if (department.id == currentUser!.departmentId) {
              return department.name;
            }
          }
          return null;
        },
        orElse: () => null,
      );
    }

    return HebrewScaffold(
      title: 'הגדרות',
      body: ListView(
        children: [
          // User info section
          if (currentUser != null) ...[
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context).primaryColor.withOpacity(0.7),
                  ],
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    currentUser.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentUser.email,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      currentUser.role.hebrewName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (currentUser.departmentId != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      departmentName != null
                          ? 'מחלקה: $departmentName'
                          : 'מחלקה: לא ידוע',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Theme section
          _buildSectionHeader('מראה'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                // Dark Mode Toggle
                SwitchListTile(
                  title: const Text(
                    'מצב כהה',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    isDarkMode ? 'מצב כהה מופעל' : 'מצב כהה כבוי',
                  ),
                  value: isDarkMode,
                  onChanged: (value) {
                    ref.read(themeModeProvider.notifier).toggleTheme();
                  },
                  secondary: Icon(
                    isDarkMode ? Icons.dark_mode : Icons.light_mode,
                    color: Theme.of(context).primaryColor,
                  ),
                ),

                const Divider(height: 1),

                // Theme mode selector
                ListTile(
                  leading: Icon(
                    Icons.palette_outlined,
                    color: Theme.of(context).primaryColor,
                  ),
                  title: const Text(
                    'מצב ערכת נושא',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text('אוטומטי'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text('בהיר'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text('כהה'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // App info section
          _buildSectionHeader('מידע אפליקציה'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: Theme.of(context).primaryColor,
                  ),
                  title: const Text(
                    'גרסה',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Text('1.0.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.description_outlined,
                    color: Theme.of(context).primaryColor,
                  ),
                  title: const Text(
                    'אודות',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'Radio Inventory',
                      applicationVersion: '1.0.0',
                      applicationIcon: const Icon(Icons.radio, size: 48),
                      children: [
                        const Text(
                          'מערכת ניהול מלאי מכשירי רדיו',
                          textDirection: TextDirection.rtl,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Logout button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: AlertDialog(
                      title: const Text('התנתק'),
                      content: const Text('האם אתה בטוח שברצונך להתנתק?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('ביטול'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: const Text('התנתק'),
                        ),
                      ],
                    ),
                  ),
                );

                if (confirmed == true) {
                  await ref.read(authProvider.notifier).signOut();
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('התנתק'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }
}
