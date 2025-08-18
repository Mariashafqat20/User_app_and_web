import 'package:stackfood_multivendor/features/location/controllers/location_controller.dart';
import 'package:stackfood_multivendor/features/location/domain/models/prediction_model.dart';
import 'package:stackfood_multivendor/util/dimensions.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:stackfood_multivendor/util/styles.dart';

class LocationSearchDialog extends StatefulWidget {
  final GoogleMapController? mapController;
  final String? pickedLocation;
  final Widget? child;
  final Function(Position)? callBack;
  final bool? fromAddress;
  const LocationSearchDialog({super.key, required this.mapController, this.pickedLocation, this.child, this.callBack, this.fromAddress = false});

  @override
  State<LocationSearchDialog> createState() => _LocationSearchDialogState();
}

class _LocationSearchDialogState extends State<LocationSearchDialog> with TickerProviderStateMixin {
  final SearchController controller = SearchController();
  String? _searchingWithQuery;
  late Iterable<Widget> _lastOptions = <Widget>[];
  List<PredictionModel> _predictionList = [];
  List<String> _predictList = <String>[];
  int selectedIndex = -1;
  late AnimationController _pulseAnimationController;
  late Animation<double> _pulseAnimation;

  // Enhanced gradient colors
  final List<Color> _primaryGradient = [
    const Color(0xFF6366F1), // Indigo
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFF06B6D4), // Cyan
  ];

  @override
  void initState() {
    super.initState();

    // Initialize pulse animation
    _pulseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseAnimationController, curve: Curves.easeInOut),
    );
    _pulseAnimationController.repeat(reverse: true);

    controller.text = widget.pickedLocation ?? '';
  }

  @override
  void dispose() {
    _pulseAnimationController.dispose();
    super.dispose();
  }

  Widget _buildGradientIcon(IconData icon, {double size = 25, bool isPulsing = false}) {
    Widget iconWidget = ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: _primaryGradient,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Icon(
        icon,
        size: size,
        color: Colors.white,
      ),
    );

    if (isPulsing) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: iconWidget,
          );
        },
      );
    }

    return iconWidget;
  }

  Widget _buildEnhancedIcon(IconData icon, {double size = 24, bool isBack = false}) {
    return Container(
      width: size + 16,
      height: size + 16,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular((size + 16) / 2),
        gradient: LinearGradient(
          colors: _primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryGradient[0].withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: size - 4,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if(controller.isAttached && !controller.isOpen) {
      controller.text = widget.pickedLocation ?? '';
    }
    return GetBuilder<LocationController>(
        builder: (lController) {
          return SearchAnchor(
              searchController: controller,
              viewSurfaceTintColor: Theme.of(context).cardColor,
              isFullScreen: false,
              viewLeading: IconButton(
                onPressed: () => controller.closeView(''),
                icon: _buildEnhancedIcon(Icons.arrow_back_rounded, isBack: true),
              ),
              viewTrailing: [
                IconButton(
                  onPressed: () {
                    if(controller.text.isNotEmpty) {
                      controller.text = '';
                    } else {
                      controller.closeView('');
                    }
                  },
                  icon: _buildEnhancedIcon(Icons.clear_rounded),
                ),
              ],
              viewOnChanged: (value) async {
                // options = (await _search(value, lController)).toList();
              },
              viewConstraints: const BoxConstraints(minHeight: 100 , maxHeight: 300),

              builder: (BuildContext context, SearchController controller) {
                return widget.child ?? Container(
                  height: 50, width: 500,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                    border: Border.all(
                      color: _primaryGradient[0].withOpacity(0.2),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _primaryGradient[0].withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: Row(children: [

                    _buildGradientIcon(Icons.location_on_rounded, isPulsing: true),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    Expanded(child: Text(
                      controller.text.isNotEmpty ? controller.text : 'search_location'.tr,
                      style: robotoRegular.copyWith(color: controller.text.isEmpty ? Theme.of(context).disabledColor : Theme.of(context).textTheme.bodyMedium!.color),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    )),

                    _buildGradientIcon(Icons.search_rounded),
                  ]),
                );
              },
              suggestionsBuilder: (BuildContext context, SearchController controller) async {
                _searchingWithQuery = controller.text;
                final List<String> options = (await _search(_searchingWithQuery!, lController)).toList();
                if (_searchingWithQuery != controller.text) {
                  return _lastOptions;
                }

                _lastOptions = List<ListTile>.generate(options.length, (int index) {
                  final String location = options[index];
                  return ListTile(
                    leading: _buildGradientIcon(Icons.location_on_rounded),
                    title: Text(location),
                    onTap: () async {
                      int selectedIndex = _predictList.indexOf(location);
                      PredictionModel suggestion = _predictionList[selectedIndex];
                      Position position = await Get.find<LocationController>().setLocation(suggestion.placeId!, suggestion.description, widget.mapController);
                      if(widget.fromAddress!) {
                        widget.callBack!(position);
                      }
                      controller.closeView(location);
                    },
                  );
                });

                return _lastOptions;
              });
        }
    );

  }

  Future<Iterable<String>> _search(String query, LocationController locationController) async {
    _predictionList = await locationController.searchLocation(query);
    // if(_firstTime) {
    //   _predictionList = await Get.find<LocationController>().searchLocation(query);
    //   _firstTime = false;
    // } else {
    //   Future.delayed(const Duration(milliseconds: 0), () async {
    //     _predictionList = await locationController.searchLocation(query);
    //   });
    //   print('=======update will call========');
    // }

    if (query == '') {
      return const Iterable<String>.empty();
    }
    _predictList = [];
    for (var prediction in _predictionList) {
      _predictList.add(prediction.description!);
    }
    if(_predictList.isEmpty) {
      _predictList.add('no_address_found'.tr);
    }
    return _predictList;
  }
}