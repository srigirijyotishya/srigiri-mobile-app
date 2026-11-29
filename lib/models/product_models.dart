import 'website_content_models.dart';

class ProductCategory {
  final String id;
  final String catIcon;
  final String catName;
  final String catDescription;
  final bool catStatus;

  const ProductCategory({
    required this.id,
    required this.catIcon,
    required this.catName,
    required this.catDescription,
    required this.catStatus,
  });

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      catIcon: (json['catIcon'] ?? 'Star').toString(),
      catName: (json['catName'] ?? '').toString(),
      catDescription: (json['catDescription'] ?? '').toString(),
      catStatus: json['catStatus'] == true,
    );
  }
}

class ProductSubcategory {
  final String id;
  final String subcatIcon;
  final String subcatName;
  final String subcatDescription;
  final bool subcatStatus;
  final String categoryId;
  final String categoryName;

  const ProductSubcategory({
    required this.id,
    required this.subcatIcon,
    required this.subcatName,
    required this.subcatDescription,
    required this.subcatStatus,
    required this.categoryId,
    required this.categoryName,
  });

  factory ProductSubcategory.fromJson(Map<String, dynamic> json) {
    final rawCat = json['categoryId'];
    String catId = '';
    String catName = '';
    if (rawCat is Map<String, dynamic>) {
      catId = (rawCat['_id'] ?? rawCat['id'] ?? '').toString();
      catName = (rawCat['catName'] ?? '').toString();
    } else if (rawCat != null) {
      catId = rawCat.toString();
    }

    return ProductSubcategory(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      subcatIcon: (json['subcatIcon'] ?? 'Star').toString(),
      subcatName: (json['subcatName'] ?? '').toString(),
      subcatDescription: (json['subcatDescription'] ?? '').toString(),
      subcatStatus: json['subcatStatus'] == true,
      categoryId: catId,
      categoryName: catName,
    );
  }
}

class ProductImage {
  final String id;
  final String url;
  final String altText;
  final bool isPrimary;

  const ProductImage({
    required this.id,
    required this.url,
    required this.altText,
    required this.isPrimary,
  });

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    final rawUrl = (json['url'] ?? '').toString().trim();
    final resolvedUrl = rawUrl.isEmpty
        ? ''
        : (rawUrl.startsWith('http://') || rawUrl.startsWith('https://'))
            ? rawUrl
            : 'https://astrology-backend-uploads.s3.ap-south-1.amazonaws.com/${rawUrl.startsWith('/') ? rawUrl.substring(1) : rawUrl}';

    return ProductImage(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      url: resolvedUrl,
      altText: (json['altText'] ?? '').toString(),
      isPrimary: json['isPrimary'] == true,
    );
  }
}

class ProductItem {
  final String id;
  final String productTitle;
  final String productDescription;
  final List<String> productPoints;
  final double productPrice;
  final double salePrice;
  final double productRating;
  final double productDiscount;
  final int productQuantity;
  final bool productStatus;
  final bool isInStock;
  final bool featured;
  final String slug;
  final String sku;
  final String categoryId;
  final String categoryName;
  final String subcategoryId;
  final String subcategoryName;
  final List<ProductImage> productImages;
  final List<String> tags;
  final List<String> labels;

  const ProductItem({
    required this.id,
    required this.productTitle,
    required this.productDescription,
    required this.productPoints,
    required this.productPrice,
    required this.salePrice,
    required this.productRating,
    required this.productDiscount,
    required this.productQuantity,
    required this.productStatus,
    required this.isInStock,
    required this.featured,
    required this.slug,
    required this.sku,
    required this.categoryId,
    required this.categoryName,
    required this.subcategoryId,
    required this.subcategoryName,
    required this.productImages,
    required this.tags,
    required this.labels,
  });

  double get displayPrice =>
      (salePrice > 0 && salePrice < productPrice) ? salePrice : productPrice;

  bool get hasDiscount =>
      salePrice > 0 && productPrice > 0 && salePrice < productPrice;

  double get discountAmount => hasDiscount ? (productPrice - salePrice) : 0;

  double get effectiveRating => productRating > 0 ? productRating : 4.8;

  String get primaryImageUrl {
    if (productImages.isEmpty) return '';
    final primary = productImages.where((img) => img.isPrimary).toList();
    if (primary.isNotEmpty && primary.first.url.isNotEmpty) {
      return primary.first.url;
    }
    return productImages.first.url;
  }

  factory ProductItem.fromJson(Map<String, dynamic> json) {
    final rawImages = (json['productImages'] as List<dynamic>?) ?? [];
    final images = rawImages
        .whereType<Map<String, dynamic>>()
        .map(ProductImage.fromJson)
        .where((img) => img.url.isNotEmpty)
        .toList();

    final rawPoints = (json['productPoints'] as List<dynamic>?) ?? [];
    final points = <String>[];
    for (final item in rawPoints) {
      if (item is String && item.trim().isNotEmpty) {
        points.add(WebsiteHtmlHelper.stripHtml(item));
      } else if (item is Map<String, dynamic>) {
        final p = (item['point'] ?? item['text'] ?? '').toString().trim();
        if (p.isNotEmpty) points.add(WebsiteHtmlHelper.stripHtml(p));
      }
    }

    final rawCat = json['productCategoryId'];
    String catId = '';
    String catName = '';
    if (rawCat is Map<String, dynamic>) {
      catId = (rawCat['_id'] ?? rawCat['id'] ?? '').toString();
      catName = (rawCat['catName'] ?? '').toString();
    } else if (rawCat != null) {
      catId = rawCat.toString();
    }

    final rawSubcat = json['productSubcategoryId'];
    String subcatId = '';
    String subcatName = '';
    if (rawSubcat is Map<String, dynamic>) {
      subcatId = (rawSubcat['_id'] ?? rawSubcat['id'] ?? '').toString();
      subcatName = (rawSubcat['subcatName'] ?? '').toString();
    } else if (rawSubcat != null) {
      subcatId = rawSubcat.toString();
    }

    final rawTags = (json['tags'] as List<dynamic>?) ?? [];
    final parsedTags = <String>[];
    for (final t in rawTags) {
      if (t is String && t.trim().isNotEmpty) {
        parsedTags.add(t.trim());
      } else if (t is Map<String, dynamic>) {
        final name = (t['name'] ?? '').toString().trim();
        if (name.isNotEmpty) parsedTags.add(name);
      }
    }

    final rawLabels = (json['labels'] as List<dynamic>?) ?? [];
    final parsedLabels = <String>[];
    for (final l in rawLabels) {
      if (l is String && l.trim().isNotEmpty) {
        parsedLabels.add(l.trim());
      } else if (l is Map<String, dynamic>) {
        final name = (l['name'] ?? '').toString().trim();
        if (name.isNotEmpty) parsedLabels.add(name);
      }
    }

    final price = double.tryParse((json['productPrice'] ?? 0).toString()) ?? 0;
    final sale = double.tryParse((json['salePrice'] ?? 0).toString()) ?? price;

    return ProductItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      productTitle: (json['productTitle'] ?? '').toString(),
      productDescription: WebsiteHtmlHelper.stripHtml(
        (json['productDescription'] ?? '').toString(),
      ),
      productPoints: points,
      productPrice: price,
      salePrice: sale > 0 ? sale : price,
      productRating:
          double.tryParse((json['productRating'] ?? 0).toString()) ?? 0,
      productDiscount:
          double.tryParse((json['productDiscount'] ?? 0).toString()) ?? 0,
      productQuantity:
          int.tryParse((json['productQuantity'] ?? 0).toString()) ?? 0,
      productStatus: json['productStatus'] != false,
      isInStock: json['isInStock'] != false,
      featured: json['featured'] == true,
      slug: (json['slug'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      categoryId: catId,
      categoryName: catName,
      subcategoryId: subcatId,
      subcategoryName: subcatName,
      productImages: images,
      tags: parsedTags,
      labels: parsedLabels,
    );
  }
}

class ProductsPaginatedData {
  final List<ProductItem> products;
  final int page;
  final int limit;
  final int total;
  final int pages;

  const ProductsPaginatedData({
    required this.products,
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  factory ProductsPaginatedData.fromJson(Map<String, dynamic> json) {
    final rawProducts = (json['products'] as List<dynamic>?) ?? [];
    final pagination = (json['pagination'] as Map<String, dynamic>?) ?? {};
    final list = rawProducts
        .whereType<Map<String, dynamic>>()
        .map(ProductItem.fromJson)
        .toList();

    return ProductsPaginatedData(
      products: list,
      page: int.tryParse((pagination['page'] ?? 1).toString()) ?? 1,
      limit: int.tryParse((pagination['limit'] ?? 10).toString()) ?? 10,
      total: int.tryParse((pagination['total'] ?? list.length).toString()) ??
          list.length,
      pages: int.tryParse((pagination['pages'] ?? 1).toString()) ?? 1,
    );
  }
}

class CartItemModel {
  final String id;
  final String name;
  final double price;
  final int quantity;
  final String image;
  final String category;
  final String slug;

  const CartItemModel({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
    required this.image,
    required this.category,
    required this.slug,
  });

  CartItemModel copyWith({int? quantity}) {
    return CartItemModel(
      id: id,
      name: name,
      price: price,
      quantity: quantity ?? this.quantity,
      image: image,
      category: category,
      slug: slug,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'quantity': quantity,
        'image': image,
        'category': category,
        'slug': slug,
      };

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      price: double.tryParse((json['price'] ?? 0).toString()) ?? 0,
      quantity: int.tryParse((json['quantity'] ?? 1).toString()) ?? 1,
      image: (json['image'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
    );
  }
}

class WebsiteCheckoutMeta {
  final String whatsappPhone;
  final String canonicalUrl;

  const WebsiteCheckoutMeta({
    required this.whatsappPhone,
    required this.canonicalUrl,
  });
}
