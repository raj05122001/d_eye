import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';

class CameraChannel {
  final String name;
  final String rtspUrl;

  CameraChannel({required this.name, required this.rtspUrl});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Layout options: 4, 8, 12, 16
  int _gridCount = 4;

  // user-selected channels for each tile index
  final Map<int, CameraChannel> _channels = {};

  // controllers per tile index
  final Map<int, VlcPlayerController> _vlcControllers = {};

  @override
  void dispose() {
    for (final c in _vlcControllers.values) {
      c.dispose();
    }
    _vlcControllers.clear();
    super.dispose();
  }

  int _crossAxisCountForGrid(int gridCount) {
    // 4 => 2x2, 8 => 2 columns, 12 => 3 columns, 16 => 4 columns
    if (gridCount == 4) return 2;
    if (gridCount == 8) return 2;
    if (gridCount == 12) return 3;
    return 4; // 16
  }

  Future<void> _openChannelModal(int index) async {
    final result = await showModalBottomSheet<CameraChannel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _ChannelSheet(
        initialName: _channels[index]?.name,
        initialUrl: _channels[index]?.rtspUrl,
      ),
    );

    if (result == null) return;

    // dispose old controller if exists
    _vlcControllers[index]?.dispose();
    _vlcControllers.remove(index);

    // create new controller
    final controller = VlcPlayerController.network(
      result.rtspUrl,
      hwAcc: HwAcc.full,
      autoPlay: true,
      options: VlcPlayerOptions(),
    );

    setState(() {
      _channels[index] = result;
      _vlcControllers[index] = controller;
    });
  }

  void _openGridSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        final items = [4, 8, 12, 16];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Select Layout",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: items.map((n) {
                    final selected = _gridCount == n;
                    return ChoiceChip(
                      label: Text("$n Cameras"),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _gridCount = n);
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final crossAxis = _crossAxisCountForGrid(_gridCount);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),

      // TOP BAR (custom)
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.6,
        leading: IconButton(
          icon: const Icon(Icons.account_circle, size: 30, color: Colors.black87),
          onPressed: () {
            // TODO: open profile
          },
        ),
        title: const Text(
          "Live CCTV",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black87),
            onPressed: () {
              // TODO: notifications
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.black87),
            onPressed: () {
              // TODO: logout
            },
          ),
          const SizedBox(width: 6),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(12),
        child: GridView.builder(
          itemCount: _gridCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxis,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 16 / 10,
          ),
          itemBuilder: (_, index) {
            final channel = _channels[index];
            final controller = _vlcControllers[index];

            return _CameraTile(
              index: index,
              channel: channel,
              controller: controller,
              onAdd: () => _openChannelModal(index),
              onEdit: () => _openChannelModal(index),
            );
          },
        ),
      ),

      // Bottom-right layout selector
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openGridSelector,
        icon: const Icon(Icons.grid_view),
        label: const Text("Layout"),
      ),
    );
  }
}

class _CameraTile extends StatelessWidget {
  final int index;
  final CameraChannel? channel;
  final VlcPlayerController? controller;
  final VoidCallback onAdd;
  final VoidCallback onEdit;

  const _CameraTile({
    required this.index,
    required this.channel,
    required this.controller,
    required this.onAdd,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final hasStream = channel != null && controller != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Stack(
          children: [
            // LIVE / Placeholder
            Positioned.fill(
              child: hasStream
                  ? VlcPlayer(
                      controller: controller!,
                      aspectRatio: 16 / 10,
                      placeholder: const Center(child: CircularProgressIndicator()),
                    )
                  : Container(
                      color: const Color(0xFF111827),
                      child: Center(
                        child: InkWell(
                          onTap: onAdd,
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Icon(Icons.add, color: Colors.white, size: 32),
                          ),
                        ),
                      ),
                    ),
            ),

            // Top label bar
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  hasStream ? (channel!.name) : "Camera ${index + 1}",
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),

            // Edit button (if already set)
            if (hasStream)
              Positioned(
                right: 8,
                top: 8,
                child: InkWell(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.edit, size: 16, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChannelSheet extends StatefulWidget {
  final String? initialName;
  final String? initialUrl;

  const _ChannelSheet({this.initialName, this.initialUrl});

  @override
  State<_ChannelSheet> createState() => _ChannelSheetState();
}

class _ChannelSheetState extends State<_ChannelSheet> {
  late final TextEditingController nameCtrl;
  late final TextEditingController urlCtrl;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.initialName ?? "");
    urlCtrl = TextEditingController(text: widget.initialUrl ?? "");
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    urlCtrl.dispose();
    super.dispose();
  }

  bool _isValidRtsp(String v) {
    final s = v.trim().toLowerCase();
    return s.startsWith("rtsp://") && s.length > 10;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Add / Update Channel",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(
              labelText: "Camera Name",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: urlCtrl,
            decoration: const InputDecoration(
              labelText: "RTSP URL",
              hintText: "rtsp://username:password@ip:554/....",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                final name = nameCtrl.text.trim().isEmpty ? "Camera" : nameCtrl.text.trim();
                final url = urlCtrl.text.trim();

                if (!_isValidRtsp(url)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please enter a valid RTSP URL (starts with rtsp://)")),
                  );
                  return;
                }

                Navigator.pop(
                  context,
                  CameraChannel(name: name, rtspUrl: url),
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text("Save & Start Live"),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
