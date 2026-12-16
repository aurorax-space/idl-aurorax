Version 1.13.0 (2026-12-13)
-------------------------
- added `aurorax_map_footprint_to_altitude()` to support mapping satellite footprints to the altitude of ASI data, updated footprint crib sheets
- `aurorax_ccd_contour()` now removes lat/lon points that are outside of the field of view instead of placing them on its edge, added `keep_edge_cases` keyword
- magnetic (AACGM) coordinates are now computed at the altitude of the data instead of at zero altitude, `aacgm_height` keywords now default to `altitude_km` (110 km for `aurorax_mosaic_oplot`)
- bugfix for `aurorax_ccd_contour()` ignoring `/mag` for custom contours
- bugfixes for contour orientation in `aurorax_ccd_contour()` and `aurorax_keogram_create_custom()`, custom keograms now work for single channel images and magnetic coordinates
- `aurorax_keogram_create_custom()` now removes points that are outside of the field of view instead of placing them on its edge
- added `aurorax_calibrate_trex_blue()` to support calibrating TREx Blueline data, using flatfield, Rayleighs, and dark template calibration files, added crib sheet
- `aurorax_calibrate_rego()` and `aurorax_calibrate_trex_nir()` no longer clip negative values to zero in the dark frame subtraction
- bugfix for TREx Spectrograph skymaps being read with the altitude order of `full_map_latitude` and `full_map_longitude` reversed
- removed the altitude range limits in `aurorax_keogram_add_axis()`, `aurorax_keogram_create_custom()`, `aurorax_bounding_box_extract_metric()`, and `aurorax_mosaic_prep_skymap()`, altitudes outside of the skymap altitudes are now extrapolated
- bugfix for spectrograph data in mosaics being offset by half a spatial bin, skymap lats/lons are now treated as bin centers in `aurorax_mosaic_prep_skymap()`
- bugfix for `aurorax_mosaic_plot()` plotting a site in black when it had no data for the requested timestamp, that site (and any nan pixels) are now left out
- bugfix for `aurorax_mosaic_prep_images()` failing when a site only had one frame


Version 1.12.0 (2026-10-14)
-------------------------
- added `aurorax_geocentric_to_geodetic()` to support converting geocentric spacecraft locations and footprints to geodetic
- updated `aurorax_ephemeris_search()` docstrings to state: 
  - spacecraft ephemeris location values are geocentric, retrieved from SSCWeb
  - `nbtrace`/`sbtrace` are the field-line footprints traced to 100 km
  - `location_geo` is the sub-satellite point
- updated crib sheets that plot satellite footprints 
  - `aurorax_example_movie_satellite_footprint_trex_rgb`, `aurorax_example_ephemeris_oplot_mosaic`, and `aurorax_example_ephemeris_multi_oplot_mosaic` now plot the `nbtrace` footprint converted to geodetic instead of the `location_geo` sub-satellite point
  - note that these updates change the plotted location of spacecrafts by ~20km


Version 1.11.0 (2026-09-23)
-------------------------
- ATM changes
  - forward: added the `maxwellian_mean_energy` keyword as an alternative to `maxwellian_characteristic_energy` (at most one may be given)
  - forward: removed default Maxwellian spectrum; at least one energy flux or a `custom_spectrum` must be given
  - inverse: `precipitation_flux_spectral_type` is now required (previously defaulted to `gaussian`)
  - inverse: `characteristic_energy` is no longer returned by the API
  - fixed the inverse-to-forward example, which passed the mean energy as the characteristic energy
  - docstring fixes: inverse location limits, the custom neutral profile description, and the custom spectrum flux units


Version 1.10.2 (2026-09-22)
-------------------------
- updated machine learning metadata filter examples and tests to use the new v2 THEMIS ASI model keys (`ucalgary_themis_apa_ml_v2` and `ucalgary_themis_cloud_ml_v2`, and their `_confidence` counterparts)
- updated all documentation links to the new AuroraX documentation site, as docs.aurorax.space has been retired in favour of https://aurorax.space/docs


Version 1.10.1 (2026-09-09)
-------------------------
- added a test suite, see `tests/README.md` for how to run it
- bugfixes
  - metadata filters created with `/operator_or` were silently built with 'AND' instead
  - calibrating a single image raised an error instead of working
  - dark frame calibration wrongly zeroed the last pixel of any image stack with no negative pixels
  - supplying `data_product_types` to a data products search raised an error
  - search durations of an hour or longer were reported without the hours (an hour showed as '0 minutes')
  - February was treated as having 28 days in leap years outside 1980-2040
  - several functions raised an error on invalid input rather than returning cleanly: an out-of-range criteria block count, a conjunction search with fewer than two criteria blocks, and a conjunction search given a distance that is neither a number nor a pairings hash
  - `aurorax_fov_oplot` could stall a non-interactive session when given mismatched numbers of site latitudes and longitudes
  - `aurorax_spectra_get_intensity` carried on after reporting an invalid `spect_loc`
- corrected error messages that named the wrong function, and fixed typos in user-facing output
- added a `.gitattributes` file to keep line endings consistent


Version 1.10.0 (2026-09-09)
-------------------------
- added support for sub-minute precision conjunction searching (`/subminute_precision` keyword), updated crib sheet


Version 1.9.2 (2026-05-12)
-------------------------
- bugfix for helpers method
- added new crib sheet for satellite footprint overlay on ASI images


Version 1.9.1 (2026-02-10)
-------------------------
- bugfix for AACGM setup
- added several new crib sheets


Version 1.9.0 (2026-01-31)
-------------------------
- improvements to AACGM initialization (primarily for installations not using ipm)
- ATM model changes
  - removed support for use of ATM model version 1.0. To use this version of the model, please use a previous version of this library.
  - forward function
    - renamed `height_integrated_rayleighs_lbh` output flag to `height_integrated_rayleighs_smile_uvi_lbh`
    - renamed `emission_lbh` output flag to `emission_smile_uvi_lbh`
    - renamed `plasma_pederson_conductivity` output flag to `plasma_pedersen_conductivity`
- updated crib sheets


Version 1.8.0 (2025-12-09)
-------------------------
- added support for using with a proxy connection
- converted all functions and procedures which interact with our API and data archive to use a standardized HTTP request helper function


Version 1.7.1 (2025-09-22)
-------------------------
- bugfix for AACGM paths


Version 1.7.0 (2025-09-12)
-------------------------
- updates for ATM inversion routine
  - changed `characteristic_energy` output flag and data to `mean_energy`.
  - added `special_logic_keyword` parameter to help handle specific non-standard use cases on the backend ATM API.
  - removed `atmospheric_attenuation_correction` keyword


Version 1.6.0 (2025-07-07)
-------------------------
- added support for TREx ATM model version 2.0, enabled by default
  - This includes additional 'forward' parameters, and an expanded inversion region which now includes the area around Poker Flat.
- docstring updates


Version 1.5.0 (2025-06-23)
-------------------------
- changed initialization process (refer to README)
- added AACGM integration, including adding support for magentic coordinates in several functions (keograms, mosaics, contours, bounding box)
- added support for TREx Spectrograph data
- added support for SMILE ASI data
- added ability to create field-of-view (FoV) maps for any instrument network
- added support for TREx RGB 'burst' data, added crib sheet
- added `percentile` parameter to custom keogram function
- added `aurorax_keogram_inject_nans()` function to allow for dynamic handling of missing data, updated crib sheets to show usage
- added `aurorax_ucalgary_download_best_calibration()` function
- added support to reading functions to handle `start_dt` and `end_dt` parameters
- added support for the `first_record` keyword when reading ASI data in H5 format (TREx RGB nominal, SMILE ASI)
- updated all plotting functions to return graphics object if applicable
- improvement to grid file read function to optimize memory usage and increase performance
- bugfix for contour line orientation
- created several additional crib sheets, updated existing crib sheets
- code cleanup, docstring updates
- changed `aurorax_check_version()` function to return a struct instead of an integer
- updated `aurorax_ucalgary_get_urls()` function to include total bytes of returned URLs


Version 1.4.1 (2025-03-06)
-------------------------
- bugfix for ATM forward and inverse functions


Version 1.4.0 (2025-02-27)
-------------------------
- added support for performing conjunction searches with custom locations
- added the `aurorax_create_response_format_template()` function
- added support for using a response format when performing conjunction, ephemeris, and data product searches
- added search description methods `aurorax_conjunction_describe()`, `aurorax_ephemeris_describe()`, and `aurorax_data_product_describe()`
- added `aurorax_get_dataset()` function
- preparations for adding support for TREx Spectrograph L1 data
- added `aurorax_check_version()` function
- added `level` parameter to `aurorax_list_datasets()` function
- changed parameters for `aurorax_list_observatories()` function
  - the `name` parameter is now required, and not a keyword. New name for the input is `instrument_array`.
  - addition of `uid` optional keyword
- improvement to conjunction/ephemeris/data product searching to handle incorrect metadata filter expression operators
- many updates to example procedures (additions, updates, added content/explanations)


Version 1.3.1 (2024-11-21)
-------------------------
- bugfix for plotting mosaics with a single site, while specifying a specific scaling min/max for that site


Version 1.3.0 (2024-07-09)
-------------------------
- changed serialization of null values in ephemeris location data to be float NaN values instead of '!NULL' strings
    - applied to location_geo, location_gsm, nbtrace, sbtrace
    - not applied to metadata
- bugfix for ATM forward and inverse calculation functions for when an error occurs in the API
- added support for overplotting contours on CCD images
- added docstrings to ATM functions


Version 1.2.0 (2024-07-09)
-------------------------
- added support for TREx ATM forward and inverse calculations
- bugfix for grid file metadata readings


Version 1.1.0 (2024-07-09)
-------------------------
- added support for grid files
- bugfix to ephemeris search example


Version 1.0.0 (2024-06-20)
-------------------------
- addition of data access, reading, and analysis support functions

