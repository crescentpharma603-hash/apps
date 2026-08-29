import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../networks/api_acess.dart';
import '../../auth/login/presentation/model/login_model.dart';
import '../../../../constants/app_constants.dart';
import '../../../../helpers/di.dart';
import 'package:get/get.dart';
import '../../../../route/app_pages.dart';
import '../../../../common_wigdets/app_toast.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() async {
    // Show a small delay to let UI build if needed, though EasyLoading handles it
    WidgetsBinding.instance.addPostFrameCallback((_) {
      EasyLoading.show(status: 'Loading Profile...');
      getProfileRx.fetchProfile().then((_) {
        EasyLoading.dismiss();
      }).catchError((error) {
        EasyLoading.dismiss();
      });
    });
  }

  void _logout() {
    appData.write(kKeyIsLoggedIn, false);
    appData.remove(kKeyAccessToken);
    AppToast.info('Logged out successfully');
    Get.offAllNamed(Routes.LOGIN);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          )
        ],
      ),
      body: StreamBuilder<UserModel>(
        stream: getProfileRx.getProfileData,
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data?.username == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data!;
          final fullName = "\${user.firstName ?? ''} \${user.lastName ?? ''}".trim();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: primaryColor.withValues(alpha: 0.1),
                      child: Text(
                        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'M',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: primaryColor,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  fullName.isNotEmpty ? fullName : (user.username ?? 'MPO User'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.roleStr ?? user.roleObj?.roleName ?? 'MPO / Sales',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                
                // Info Cards
                _buildInfoCard(
                  icon: Icons.badge,
                  title: 'Employee ID',
                  value: user.employeeId ?? 'N/A',
                  color: Colors.blue,
                ),
                const SizedBox(height: 16),
                _buildInfoCard(
                  icon: Icons.person_outline,
                  title: 'Username',
                  value: user.username ?? 'N/A',
                  color: Colors.orange,
                ),
                const SizedBox(height: 16),
                _buildInfoCard(
                  icon: Icons.email_outlined,
                  title: 'Email Address',
                  value: user.email ?? 'N/A',
                  color: Colors.red,
                ),
                const SizedBox(height: 16),
                _buildInfoCard(
                  icon: Icons.phone_outlined,
                  title: 'Contact Number',
                  value: user.contact ?? 'N/A',
                  color: Colors.green,
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
