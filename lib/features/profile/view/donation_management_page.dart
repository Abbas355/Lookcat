import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class DonationManagementPage extends StatefulWidget {
  final String? userHandle;
  final String? userName;

  const DonationManagementPage({super.key, this.userHandle, this.userName});

  @override
  State<DonationManagementPage> createState() => _DonationManagementPageState();
}

class _DonationManagementPageState extends State<DonationManagementPage> {
  final GraphQLService _graphQLService = GraphQLService();

  List<Map<String, dynamic>> _donationRequests = [];
  bool _isLoading = false;

  // 작성 화면 온/오프
  bool _isAddingNew = false;

  // 작성 폼
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String? _selectedCatHandle;
  String? _selectedCatName;

  // 내 고양이
  List<Map<String, dynamic>> _userCats = [];
  bool _isLoadingCats = false;

  // 빠른검색
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _isSearching = false;
  String _searchQuery = '';
  List<Map<String, dynamic>> _searchResults = [];
  bool _showSearchResults = false;
  String? _selectedProductId;
  String? _selectedProductName;
  double? _selectedProductPrice;

  @override
  void initState() {
    super.initState();
    _loadDonationRequests();
    _loadUserCats();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  // ---------- data ----------
  Future<void> _loadUserCats() async {
    if (widget.userHandle == null) return;
    setState(() => _isLoadingCats = true);
    try {
      final cats = await _graphQLService.getCatUsersByUserHandle(
        userHandle: widget.userHandle!,
      );
      if (mounted) {
        setState(() {
          _userCats = cats;
          _isLoadingCats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingCats = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('고양이 목록 실패: $e')));
      }
    }
  }

  Future<void> _loadDonationRequests() async {
    if (widget.userHandle == null) return;
    setState(() => _isLoading = true);
    try {
      final requests = await _graphQLService.getUserDonationRequests(
        userHandle: widget.userHandle!,
      );
      final formatted = requests.map((r) {
        final targetAmount = (r['targetAmount'] ?? 0.0).toDouble();
        final donatedAmount = (r['donatedAmount'] ?? 0.0).toDouble();
        final completeness = targetAmount > 0
            ? ((donatedAmount / targetAmount) * 100).round()
            : 0;

        return {
          'id': r['reqHandle'],
          'title': r['title'] ?? '제목 없음',
          'description': r['description'] ?? '설명 없음',
          'catHandle': r['catHandle'],
          'goodsName': r['goodsName'] ?? '상품명 없음',
          'targetAmount': targetAmount,
          'donatedAmount': donatedAmount,
          'status': r['status'] ?? 'active',
          'createdAt': _parseDateTime(r['createdAt']),
          'completeness': completeness,
        };
      }).toList();
      if (mounted) setState(() => _donationRequests = formatted);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('목록 로드 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  DateTime _parseDateTime(dynamic v) {
    if (v is DateTime) return v;
    if (v is String) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
    }
    return DateTime.now();
  }

  // ---------- quick search ----------
  void _onSearchChanged() {
    final q = _searchController.text.trim();
    if (q == _searchQuery) return;
    _searchQuery = q;
    _searchDebounce?.cancel();

    if (q.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
        _showSearchResults = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _showSearchResults = true;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      _searchProducts(q);
    });
  }

  Future<void> _searchProducts(String query) async {
    try {
      final results = await _graphQLService.searchProducts(query: query);
      final formatted = results.map((p) {
        return {
          'id': p['id'] ?? '',
          'name': p['name'] ?? '상품명 없음',
          'company': p['company'] ?? '제조사 없음',
          'price': (p['price'] ?? 0.0).toDouble(),
          'category': _getCategoryFromProduct(p['name'] ?? ''),
        };
      }).toList();
      if (!mounted) return;
      setState(() {
        _searchResults = formatted;
        _isSearching = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('상품 검색 실패: $e')));
      }
    }
  }

  String _getCategoryFromProduct(String name) {
    final s = name.toLowerCase();
    if (s.contains('사료') || s.contains('feed') || s.contains('food'))
      return '사료';
    if (s.contains('간식') || s.contains('treat') || s.contains('snack'))
      return '간식';
    if (s.contains('모래') || s.contains('litter') || s.contains('sand'))
      return '모래';
    if (s.contains('장난감') || s.contains('toy')) return '장난감';
    if (s.contains('용품') || s.contains('accessory')) return '용품';
    return '기타';
  }

  String _won(num n) =>
      '₩' +
      n
          .toStringAsFixed(0)
          .replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]},',
          );

  // ---------- actions ----------
  void _showAddDonationRequest() {
    setState(() {
      _isAddingNew = true;
      _titleController.clear();
      _descriptionController.clear();
      _searchController.clear();
      _searchQuery = '';
      _selectedProductId = null;
      _selectedProductName = null;
      _selectedProductPrice = null;
      _selectedCatHandle = null;
      _selectedCatName = null;
      _searchResults = [];
      _isSearching = false;
      _showSearchResults = false;
    });
  }

  void _cancelAdd() {
    setState(() {
      _isAddingNew = false;
    });
  }

  Future<void> _submitDonationRequest() async {
    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty ||
        _selectedProductId == null ||
        _selectedCatHandle == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('모든 필드를 입력해주세요.')));
      return;
    }

    try {
      await _graphQLService.createDonationRequest(
        userHandle: widget.userHandle!,
        catHandle: _selectedCatHandle!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        goodsHandle: _selectedProductId!,
        targetAmount: _selectedProductPrice!,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${_titleController.text.trim()}" 등록 완료!'),
          backgroundColor: Colors.green.shade600,
        ),
      );

      _cancelAdd();
      _loadDonationRequests();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('등록 실패: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          '모금 관리',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          if (!_isAddingNew)
            IconButton(
              icon: const Icon(Icons.add, color: Colors.blue),
              onPressed: _showAddDonationRequest,
            ),
        ],
      ),
      body: _isAddingNew ? _buildAddScreen() : _buildListScreen(),
    );
  }

  // 리스트 화면 (작성 중이 아닐 때만)
  Widget _buildListScreen() {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : (_donationRequests.isEmpty
              ? _buildEmptyState()
              : _buildDonationRequestsList());
  }

  // 풀스크린 작성 화면
  Widget _buildAddScreen() {
    final showSearchPanel =
        _searchQuery.isEmpty ||
        _isSearching ||
        (_showSearchResults && _searchQuery.isNotEmpty);

    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 상단 헤더
            Row(
              children: [
                Text(
                  '새 모금 요청 작성',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono',
                    color: Colors.blue.shade700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _cancelAdd,
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 제목
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: '제목',
                hintText: '예: 고양이 사료가 필요해요',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // 설명
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '설명',
                hintText: '구체적인 설명을 작성해주세요',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // 고양이 선택
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: PopupMenuButton<String>(
                onSelected: (String handle) {
                  final cat = _userCats.firstWhere(
                    (c) => c['cat_handle'] == handle,
                  );
                  setState(() {
                    _selectedCatHandle = handle;
                    _selectedCatName = cat['cat_name'] ?? handle;
                  });
                },
                itemBuilder: (_) {
                  if (_isLoadingCats) {
                    return [
                      const PopupMenuItem(
                        enabled: false,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ];
                  }
                  if (_userCats.isEmpty) {
                    return [
                      const PopupMenuItem(
                        enabled: false,
                        child: Text('등록된 고양이가 없습니다'),
                      ),
                    ];
                  }
                  return _userCats.map((cat) {
                    final sel = _selectedCatHandle == cat['cat_handle'];
                    return PopupMenuItem<String>(
                      value: cat['cat_handle'],
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundImage: cat['profile_img'] != null
                                ? NetworkImage(cat['profile_img'])
                                : null,
                            child: cat['profile_img'] == null
                                ? const Icon(Icons.pets, size: 16)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat['cat_name'] ?? cat['cat_handle'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '@${cat['cat_handle']}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (sel)
                            const Icon(
                              Icons.check,
                              color: Colors.green,
                              size: 20,
                            ),
                        ],
                      ),
                    );
                  }).toList();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.pets, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedCatName ?? '고양이를 선택하세요',
                          style: TextStyle(
                            color: _selectedCatName != null
                                ? Colors.black
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      Icon(
                        _selectedCatName != null
                            ? Icons.check_circle
                            : Icons.arrow_drop_down,
                        color: _selectedCatName != null
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 검색 입력
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: '필요한 상품 검색 (실시간)',
                hintText: '예: Royal Canin, 모래, 간식…',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _searchResults = [];
                                  _showSearchResults = false;
                                });
                              },
                            )
                          : null),
              ),
            ),
            const SizedBox(height: 10),

            // 검색 결과 / 힌트
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: showSearchPanel
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: _buildSearchPanel(),
                    )
                  : const SizedBox.shrink(),
            ),

            // 선택된 상품
            if (_selectedProductId != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.blue.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedProductName!,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(_won(_selectedProductPrice!)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() {
                          _selectedProductId = null;
                          _selectedProductName = null;
                          _selectedProductPrice = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // 등록 버튼
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitDonationRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  '모금 요청 등록',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchPanel() {
    if (_searchQuery.isEmpty) return _hintList();
    if (_isSearching) return const Center(child: CircularProgressIndicator());
    if (_searchResults.isEmpty)
      return _addGoodsTile(context, _searchQuery, emptyState: true);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: Colors.grey.shade200),
      itemBuilder: (context, index) {
        final product = _searchResults[index];
        final isSelected = _selectedProductId == product['id'];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue.shade100,
            child: const Icon(Icons.shopping_bag, color: Colors.blue),
          ),
          title: _highlight(product['name'], _searchQuery),
          subtitle: Text(
            '${product['company']} · ${product['category']}',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          trailing: Text(
            _won(product['price']),
            style: TextStyle(
              fontFamily: 'Roboto Mono',
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade700,
            ),
          ),
          selected: isSelected,
          onTap: () {
            setState(() {
              _selectedProductId = product['id'];
              _selectedProductName = product['name'];
              _selectedProductPrice = (product['price'] as num).toDouble();
              _showSearchResults = false; // 선택 후 접기
            });
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('"${product['name']}" 선택됨')));
          },
        );
      },
    );
  }

  // 추천 키워드
  Widget _hintList() {
    final hints = [
      '로얄캐닌',
      '오리젠',
      '아카나',
      '퓨리나',
      '힐스',
      '사료',
      '간식',
      '모래',
      '헤어볼',
      '요로',
    ];
    return ListView(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Text(
            '추천 키워드',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: hints
              .map(
                (h) => ActionChip(
                  label: Text(h),
                  onPressed: () {
                    _searchController.text = h;
                    _searchController.selection = TextSelection.fromPosition(
                      TextPosition(offset: h.length),
                    );
                    _onSearchChanged();
                  },
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  // “+ 상품 추가하기”
  Widget _addGoodsTile(
    BuildContext context,
    String q, {
    bool emptyState = false,
  }) {
    final tile = ListTile(
      leading: const Icon(Icons.add_circle_outline, color: Colors.blue),
      title: const Text('+ 상품 추가하기'),
      subtitle: Text('“$q”로 새 상품 등록'),
      onTap: () {
        // TODO: 상품 추가 화면으로 이동
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('상품 추가 화면으로 이동 (검색어: "$q")')));
      },
    );

    if (emptyState) {
      return ListView(
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        children: [
          ListTile(
            leading: const Icon(Icons.search_off, color: Colors.grey),
            title: const Text('검색 결과가 없어요'),
            subtitle: const Text('상품을 직접 추가해볼까요?'),
          ),
          const Divider(height: 1),
          tile,
        ],
      );
    }
    return tile;
  }

  // 텍스트 하이라이트
  Widget _highlight(String text, String query) {
    if (query.isEmpty) {
      return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final i = lower.indexOf(q);
    if (i < 0) {
      return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    final pre = text.substring(0, i);
    final mid = text.substring(i, i + q.length);
    final post = text.substring(i + q.length);
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: [
          TextSpan(
            text: pre,
            style: const TextStyle(color: Colors.black),
          ),
          const TextSpan(text: ''), // keep structure
          TextSpan(
            text: mid,
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(
            text: post,
            style: const TextStyle(color: Colors.black),
          ),
        ],
      ),
    );
  }

  // 빈상태/리스트
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            '아직 모금 요청이 없습니다',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontFamily: 'Roboto Mono',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '필요한 물품이 있다면 모금 요청을 등록해보세요',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
              fontFamily: 'Roboto Mono',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddDonationRequest,
            icon: const Icon(Icons.add),
            label: const Text('첫 모금 요청 등록'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonationRequestsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _donationRequests.length,
      itemBuilder: (context, index) {
        final r = _donationRequests[index];
        final createdAt = r['createdAt'] as DateTime;
        final timeAgo = _timeAgo(createdAt);

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        r['title'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: r['status'] == 'active'
                            ? Colors.green.shade100
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        r['status'] == 'active' ? '진행중' : '완료',
                        style: TextStyle(
                          fontSize: 12,
                          color: r['status'] == 'active'
                              ? Colors.green.shade700
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  r['description'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shopping_bag, color: Colors.blue.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          r['goodsName'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Roboto Mono',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.trending_up,
                          color: Colors.orange.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${r['completeness']}% 달성',
                          style: TextStyle(
                            color: Colors.orange.shade600,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Roboto Mono',
                          ),
                        ),
                      ],
                    ),
                    Text(
                      timeAgo,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: (r['completeness'] as num).toDouble() / 100,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation(Colors.orange.shade600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inDays > 0) return '${d.inDays}일 전';
    if (d.inHours > 0) return '${d.inHours}시간 전';
    if (d.inMinutes > 0) return '${d.inMinutes}분 전';
    return '방금 전';
  }
}
