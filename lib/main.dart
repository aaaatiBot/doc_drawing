import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'tutor_service.dart';

void main() => runApp(const MaterialApp(home: DrawingStudio()));

class DrawingStudio extends StatefulWidget {
  const DrawingStudio({super.key});
  @override
  State<DrawingStudio> createState() => _DrawingStudioState();
}

class _DrawingStudioState extends State<DrawingStudio> {
  final TutorService _tutor = TutorService();
  Uint8List? _goalImg, _paperImg;
  String _medium = 'Sketching', _review = "Select your style to begin!";
  String _instruction = "First, pick a goal image from your gallery.";
  List<dynamic> _problems = [];
  double _rating = 0;
  final List<Uint8List> _gallery = [];

  // STEP 1: Pick Goal (Gallery)
  Future<void> _pickGoal() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() {
        _goalImg = bytes;
        _review = "Goal set! Here is how to start:";
        _instruction = _tutor.mediaData[_medium]!['start'];
      });
    }
  }

  // STEP 2: Submit Review (Camera)
  Future<void> _submitReview() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1024);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    setState(() => _paperImg = bytes);

    final data = await _tutor.getFeedback(goal: _goalImg!, paper: bytes, medium: _medium);
    setState(() {
      _review = data['review'];
      _rating = (data['rating'] as num).toDouble();
      _problems = data['problems'];
      _instruction = data['next_instruction'];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Drawing Studio"), actions: [
        IconButton(icon: const Icon(Icons.collections), onPressed: _showHistory),
      ]),
      body: SingleChildScrollView(
        child: Column(children: [
          _buildMediumPicker(),
          _buildItemsList(),
          if (_goalImg != null) _buildComparisonView(),
          _buildFeedbackCard(),
        ]),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildMediumPicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _tutor.mediaData.keys.map((m) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ChoiceChip(label: Text(m), selected: _medium == m, onSelected: (s) => setState(() => _medium = m)),
        )).toList(),
      ),
    );
  }

  Widget _buildComparisonView() {
    return Container(
      height: 300,
      color: Colors.black12,
      child: InteractiveViewer(
        maxScale: 4.0,
        child: Row(children: [
          Expanded(child: Image.memory(_goalImg!, fit: BoxFit.contain)),
          const VerticalDivider(color: Colors.white, width: 2),
          Expanded(child: _paperImg == null
              ? const Center(child: Text("Take a photo of your paper"))
              : Image.memory(_paperImg!, fit: BoxFit.contain)),
        ]),
      ),
    );
  }

  Widget _buildFeedbackCard() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_rating > 0) Row(children: List.generate(5, (i) => Icon(i < _rating ? Icons.star : Icons.star_border, color: Colors.amber))),
            const SizedBox(height: 10),
            Text(_review, style: const TextStyle(fontWeight: FontWeight.bold)),
            const Divider(),
            const Text("NEXT STEP:", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
            Text(_instruction),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: _problems.map((p) => ActionChip(
                label: Text(p['issue']),
                onPressed: () => _showSolution(p['issue'], p['solution'])
            )).toList()),
          ]),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return BottomAppBar(
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        TextButton.icon(onPressed: _pickGoal, icon: const Icon(Icons.image), label: const Text("Goal")),
        TextButton.icon(onPressed: _goalImg == null ? null : _submitReview, icon: const Icon(Icons.camera_alt), label: const Text("Review")),
        ElevatedButton(onPressed: () {
          if (_paperImg != null) _gallery.add(_paperImg!);
          setState(() { _goalImg = null; _paperImg = null; _rating = 0; });
        }, child: const Text("FINALIZE")),
      ]),
    );
  }

  // --- Helper Dialogs ---
  void _showSolution(String title, String sol) => showDialog(context: context, builder: (c) => AlertDialog(title: Text(title), content: Text(sol)));

  void _showHistory() => showModalBottomSheet(context: context, builder: (c) => GridView.count(
    crossAxisCount: 3, children: _gallery.map((g) => Image.memory(g, fit: BoxFit.cover)).toList(),
  ));

  Widget _buildItemsList() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Wrap(spacing: 5, children: _tutor.mediaData[_medium]!['items'].map<Widget>((i) => Chip(label: Text(i))).toList()),
    );
  }
}