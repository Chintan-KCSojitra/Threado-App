import 'color_list_response.dart';
import 'company_list_response.dart';
import 'list_page.dart';
import 'materials_list_response.dart';

/// A complete selection can replace an earlier one, including individual nulls.
typedef ProductFilters = ({String? company, String? color, String? material});

const ProductFilters noProductFilters = (company: null, color: null, material: null);

enum ProductFacet { company, color, material }

extension ProductFilterSelection on ProductFilters {
  int get count => (company == null ? 0 : 1) + (color == null ? 0 : 1) + (material == null ? 0 : 1);

  ProductFilters toggle(ProductFacet facet, String? value) {
    final id = recordId(value);
    if (id == null) return this;
    return (
      company: facet == ProductFacet.company ? (id == company ? null : id) : company,
      color: facet == ProductFacet.color ? (id == color ? null : id) : color,
      material: facet == ProductFacet.material ? (id == material ? null : id) : material,
    );
  }

  Map<String, dynamic> get query => {
    if (company != null) 'company_id': company,
    if (color != null) 'color_id': color,
    if (material != null) 'material_id': material,
  };
}

class ProductFilterSheetState {
  const ProductFilterSheetState({
    required this.companies,
    required this.colors,
    required this.materials,
    required this.filters,
    required this.isFiltersLoading,
    required this.filtersLoaded,
    required this.filtersLoadError,
  });

  final List<CompanyListData> companies;
  final List<ColorListData> colors;
  final List<MaterialsData> materials;
  final ProductFilters filters;
  final bool isFiltersLoading;
  final bool filtersLoaded;
  final String? filtersLoadError;
}
