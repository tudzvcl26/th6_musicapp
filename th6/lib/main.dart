import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Firebase trước khi chạy app.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

// Widget gốc của ứng dụng.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Online Music App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

// Kiểm tra trạng thái đăng nhập.
// Nếu đã đăng nhập thì vào HomeScreen, nếu chưa thì vào LoginScreen.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const MusicHomeScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

// Màn hình đăng nhập và đăng ký tài khoản.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLogin = true;
  bool isLoading = false;

  // Đăng nhập hoặc đăng ký bằng Firebase Authentication.
  Future<void> submitAuth() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage('Vui lòng nhập email và mật khẩu');
      return;
    }

    try {
      setState(() {
        isLoading = true;
      });

      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final result = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? 'Có lỗi xảy ra');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Hiển thị thông báo lỗi hoặc trạng thái.
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Giải phóng controller khi màn hình bị hủy.
  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Giao diện đăng nhập / đăng ký.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isLogin ? 'Đăng nhập' : 'Đăng ký'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Icon(
                  Icons.music_note,
                  size: 90,
                  color: Colors.deepPurple,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mật khẩu',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : submitAuth,
                    child: isLoading
                        ? const CircularProgressIndicator()
                        : Text(isLogin ? 'Đăng nhập' : 'Đăng ký'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      isLogin = !isLogin;
                    });
                  },
                  child: Text(
                    isLogin
                        ? 'Chưa có tài khoản? Đăng ký'
                        : 'Đã có tài khoản? Đăng nhập',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Model dữ liệu bài hát.
class Song {
  final String id;
  final String title;
  final String artist;
  final String imageUrl;
  final String audioUrl;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.imageUrl,
    required this.audioUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'imageUrl': imageUrl,
      'audioUrl': audioUrl,
    };
  }
}

// Danh sách nhạc mẫu.
// Các file audio được stream trực tiếp từ URL, không tải về máy.
final List<Song> demoSongs = [
  Song(
    id: 'song_1',
    title: 'Dream Sound',
    artist: 'SoundHelix',
    imageUrl: 'https://picsum.photos/seed/music1/500/500',
    audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
  ),
  Song(
    id: 'song_2',
    title: 'Night Vibe',
    artist: 'SoundHelix',
    imageUrl: 'https://picsum.photos/seed/music2/500/500',
    audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
  ),
  Song(
    id: 'song_3',
    title: 'Summer Beat',
    artist: 'SoundHelix',
    imageUrl: 'https://picsum.photos/seed/music3/500/500',
    audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
  ),
  Song(
    id: 'song_4',
    title: 'Rain Melody',
    artist: 'SoundHelix',
    imageUrl: 'https://picsum.photos/seed/music4/500/500',
    audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
  ),
  Song(
    id: 'song_5',
    title: 'City Light',
    artist: 'SoundHelix',
    imageUrl: 'https://picsum.photos/seed/music5/500/500',
    audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
  ),
];

// Màn hình chính: hiển thị danh sách bài hát, tìm kiếm và playlist.
class MusicHomeScreen extends StatefulWidget {
  const MusicHomeScreen({super.key});

  @override
  State<MusicHomeScreen> createState() => _MusicHomeScreenState();
}

class _MusicHomeScreenState extends State<MusicHomeScreen> {
  final AudioPlayer audioPlayer = AudioPlayer();
  final searchController = TextEditingController();

  int currentIndex = 0;
  String keyword = '';

  // Lọc bài hát theo tên bài hát hoặc nghệ sĩ.
  List<Song> get filteredSongs {
    if (keyword.isEmpty) return demoSongs;

    return demoSongs.where((song) {
      final title = song.title.toLowerCase();
      final artist = song.artist.toLowerCase();
      final search = keyword.toLowerCase();

      return title.contains(search) || artist.contains(search);
    }).toList();
  }

  // Lấy UID của người dùng hiện tại.
  String get uid {
    return FirebaseAuth.instance.currentUser!.uid;
  }

  // Phát bài hát được chọn từ danh sách.
  Future<void> playSong(int index) async {
    try {
      setState(() {
        currentIndex = index;
      });

      final song = demoSongs[currentIndex];

      await audioPlayer.setUrl(song.audioUrl);
      await audioPlayer.play();
    } catch (e) {
      showMessage('Không thể phát bài hát');
    }
  }

  // Chuyển sang bài tiếp theo.
  Future<void> nextSong() async {
    if (currentIndex < demoSongs.length - 1) {
      await playSong(currentIndex + 1);
    } else {
      await playSong(0);
    }
  }

  // Quay lại bài trước đó.
  Future<void> previousSong() async {
    if (currentIndex > 0) {
      await playSong(currentIndex - 1);
    } else {
      await playSong(demoSongs.length - 1);
    }
  }

  // Lưu hoặc bỏ thích bài hát trong Firestore.
  Future<void> toggleLike(Song song, bool isLiked) async {
    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('likedSongs')
        .doc(song.id);

    if (isLiked) {
      await docRef.delete();
      showMessage('Đã bỏ thích bài hát');
    } else {
      await docRef.set({
        ...song.toMap(),
        'likedAt': FieldValue.serverTimestamp(),
      });
      showMessage('Đã thích bài hát');
    }
  }

  // Lưu bài hát vào playlist cá nhân.
  Future<void> addToPlaylist(Song song) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('playlist')
        .doc(song.id)
        .set({
      ...song.toMap(),
      'addedAt': FieldValue.serverTimestamp(),
    });

    showMessage('Đã lưu vào playlist cá nhân');
  }

  // Xóa bài hát khỏi playlist cá nhân.
  Future<void> removeFromPlaylist(String songId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('playlist')
        .doc(songId)
        .delete();

    showMessage('Đã xóa khỏi playlist');
  }

  // Đăng xuất tài khoản.
  Future<void> logout() async {
    await audioPlayer.stop();
    await FirebaseAuth.instance.signOut();
  }

  // Hiển thị thông báo nhanh.
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Giải phóng audio player và controller.
  @override
  void dispose() {
    audioPlayer.dispose();
    searchController.dispose();
    super.dispose();
  }

  // Giao diện màn hình chính.
  @override
  Widget build(BuildContext context) {
    final currentSong = demoSongs[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Music App'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          buildSearchBox(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Text(
                  'Danh sách bài hát',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...filteredSongs.map((song) {
                  final realIndex = demoSongs.indexWhere((s) => s.id == song.id);
                  return buildSongItem(song, realIndex);
                }),
                const SizedBox(height: 20),
                const Text(
                  'Playlist cá nhân',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                buildPersonalPlaylist(),
              ],
            ),
          ),
          buildMiniPlayer(currentSong),
        ],
      ),
    );
  }

  // Ô tìm kiếm bài hát.
  Widget buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() {
            keyword = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Tìm bài hát hoặc nghệ sĩ...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // Một item bài hát trong danh sách.
  Widget buildSongItem(Song song, int index) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('likedSongs')
          .doc(song.id)
          .snapshots(),
      builder: (context, snapshot) {
        final isLiked = snapshot.data?.exists ?? false;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                song.imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            ),
            title: Text(
              song.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(song.artist),
            onTap: () {
              playSong(index);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlayerScreen(
                    songs: demoSongs,
                    currentIndex: currentIndex,
                    audioPlayer: audioPlayer,
                    onNext: nextSong,
                    onPrevious: previousSong,
                    onChangeIndex: (newIndex) {
                      setState(() {
                        currentIndex = newIndex;
                      });
                    },
                  ),
                ),
              );
            },
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : null,
                  ),
                  onPressed: () {
                    toggleLike(song, isLiked);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.playlist_add),
                  onPressed: () {
                    addToPlaylist(song);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Hiển thị playlist cá nhân đã lưu trong Firestore.
  Widget buildPersonalPlaylist() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('playlist')
          .orderBy('addedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Chưa có bài hát nào trong playlist.'),
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final song = Song(
              id: data['id'],
              title: data['title'],
              artist: data['artist'],
              imageUrl: data['imageUrl'],
              audioUrl: data['audioUrl'],
            );

            final index = demoSongs.indexWhere((s) => s.id == song.id);

            return Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    song.imageUrl,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(song.title),
                subtitle: Text(song.artist),
                onTap: () {
                  if (index != -1) {
                    playSong(index);
                  }
                },
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () {
                    removeFromPlaylist(song.id);
                  },
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // Mini player ở dưới màn hình chính.
  Widget buildMiniPlayer(Song song) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              song.imageUrl,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(song.artist),
              ],
            ),
          ),
          StreamBuilder<PlayerState>(
            stream: audioPlayer.playerStateStream,
            builder: (context, snapshot) {
              final isPlaying = snapshot.data?.playing ?? false;

              return IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause_circle : Icons.play_circle,
                  size: 36,
                ),
                onPressed: () async {
                  if (isPlaying) {
                    await audioPlayer.pause();
                  } else {
                    if (audioPlayer.audioSource == null) {
                      await playSong(currentIndex);
                    } else {
                      await audioPlayer.play();
                    }
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// Màn hình phát nhạc chi tiết.
class PlayerScreen extends StatefulWidget {
  final List<Song> songs;
  final int currentIndex;
  final AudioPlayer audioPlayer;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;
  final void Function(int newIndex) onChangeIndex;

  const PlayerScreen({
    super.key,
    required this.songs,
    required this.currentIndex,
    required this.audioPlayer,
    required this.onNext,
    required this.onPrevious,
    required this.onChangeIndex,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late int index;

  // Khởi tạo index bài hát hiện tại.
  @override
  void initState() {
    super.initState();
    index = widget.currentIndex;
  }

  // Lấy bài hát hiện tại.
  Song get currentSong {
    return widget.songs[index];
  }

  // Format thời gian từ Duration sang mm:ss.
  String formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  // Chuyển bài tiếp theo và cập nhật giao diện.
  Future<void> next() async {
    await widget.onNext();

    setState(() {
      if (index < widget.songs.length - 1) {
        index++;
      } else {
        index = 0;
      }
    });

    widget.onChangeIndex(index);
  }

  // Quay lại bài trước và cập nhật giao diện.
  Future<void> previous() async {
    await widget.onPrevious();

    setState(() {
      if (index > 0) {
        index--;
      } else {
        index = widget.songs.length - 1;
      }
    });

    widget.onChangeIndex(index);
  }

  // Giao diện màn hình phát nhạc.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đang phát'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(
                currentSong.imageUrl,
                width: 280,
                height: 280,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              currentSong.title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              currentSong.artist,
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            buildProgressBar(),
            const SizedBox(height: 20),
            buildControlButtons(),
          ],
        ),
      ),
    );
  }

  // Thanh progress của bài hát.
  Widget buildProgressBar() {
    return StreamBuilder<Duration>(
      stream: widget.audioPlayer.positionStream,
      builder: (context, positionSnapshot) {
        final position = positionSnapshot.data ?? Duration.zero;
        final duration = widget.audioPlayer.duration ?? Duration.zero;

        return Column(
          children: [
            Slider(
              min: 0,
              max: duration.inSeconds.toDouble() == 0
                  ? 1
                  : duration.inSeconds.toDouble(),
              value: position.inSeconds
                  .clamp(0, duration.inSeconds == 0 ? 1 : duration.inSeconds)
                  .toDouble(),
              onChanged: (value) async {
                await widget.audioPlayer.seek(
                  Duration(seconds: value.toInt()),
                );
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatDuration(position)),
                Text(formatDuration(duration)),
              ],
            ),
          ],
        );
      },
    );
  }

  // Các nút Previous, Play/Pause, Next.
  Widget buildControlButtons() {
    return StreamBuilder<PlayerState>(
      stream: widget.audioPlayer.playerStateStream,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data?.playing ?? false;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 48,
              icon: const Icon(Icons.skip_previous),
              onPressed: previous,
            ),
            const SizedBox(width: 20),
            IconButton(
              iconSize: 72,
              icon: Icon(
                isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              ),
              onPressed: () async {
                if (isPlaying) {
                  await widget.audioPlayer.pause();
                } else {
                  await widget.audioPlayer.play();
                }
              },
            ),
            const SizedBox(width: 20),
            IconButton(
              iconSize: 48,
              icon: const Icon(Icons.skip_next),
              onPressed: next,
            ),
          ],
        );
      },
    );
  }
}