; -------------------------------------------------------------
; Copyright 2024 University of Calgary
;
; Licensed under the Apache License, Version 2.0 (the "License");
; you may not use this file except in compliance with the License.
; You may obtain a copy of the License at
;
; http://www.apache.org/licenses/LICENSE-2.0
;
; Unless required by applicable law or agreed to in writing, software
; distributed under the License is distributed on an "AS IS" BASIS,
; WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
; See the License for the specific language governing permissions and
; limitations under the License.
; -------------------------------------------------------------
;
; Tests for the contours of aurorax_ccd_contour(), using a small made up
; skymap. No real skymap is needed, the magnetic contours need the AACGM coefficient
; files bundled in libs/aacgm.

pro aurorax_test_ccd_contour
  compile_opt idl2

  ; a 20x20 pixel skymap with a circular field of view, 0.1 degrees of latitude
  ; and 0.2 degrees of longitude per pixel, the same at every altitude
  n = 21
  lats = rebin(reform(60.0 + 0.1 * findgen(n), 1, n), n, n)
  lons = rebin(-100.0 + 0.2 * findgen(n), n, n)
  outside = where(sqrt((rebin(findgen(n), n, n) - 10) ^ 2 + (rebin(reform(findgen(n), 1, n), n, n) - 10) ^ 2) gt 8)
  lats[outside] = !values.f_nan
  lons[outside] = !values.f_nan

  ; zenith pixel off centre, azimuth from north (up) through east
  zenith_x = 12
  zenith_y = 7
  dx = rebin(findgen(n - 1), n - 1, n - 1) - zenith_x
  dy = rebin(reform(findgen(n - 1), 1, n - 1), n - 1, n - 1) - zenith_y
  skymap = { $
    full_elevation: 90.0 - 6.0 * sqrt(dx ^ 2 + dy ^ 2), $
    full_azimuth: (atan(dx, dy) * !radeg + 360.0) mod 360.0, $
    full_map_altitude: [90000.0, 110000.0, 150000.0], $
    full_map_latitude: [[[lats]], [[lats]], [[lats]]], $
    full_map_longitude: [[[lons]], [[lons]], [[lons]]]}

  ; one point in the middle of the field of view, and one in the corner of the
  ; skymap's lat/lon range, where the field of view does not reach
  inside_lat = 61.0
  inside_lon = -98.0
  corner_lat = 60.3
  corner_lon = -99.5

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- points inside the field of view'
  ; -----------------------------------------------------------
  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat], contour_lons = [inside_lon], altitude_km = 110)
  atest_n_elements, ccd, 2, 'one point in gives one x and one y'
  atest_equal, ccd[0, 0], 9, 'the point in the middle lands on the middle column'
  atest_equal, ccd[0, 1], 9, 'the point in the middle lands on the middle row'

  ccd = aurorax_ccd_contour(skymap, contour_lats = [60.5], contour_lons = [-98.4], altitude_km = 110)
  atest_equal, ccd[0, 0], 7, 'a point left of the middle lands on its own column'
  atest_equal, ccd[0, 1], 4, 'a point below the middle lands on its own row'

  ccd = aurorax_ccd_contour(skymap, contour_lats = [60.5], contour_lons = [-98.4], altitude_km = 110, /no_auto_flip)
  atest_equal, ccd[0, 1], 4, 'no_auto_flip does not change the row'

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- azimuth and elevation'
  ; -----------------------------------------------------------
  ccd = aurorax_ccd_contour(skymap, constant_elevation = 90)
  atest_equal, ccd[0, 0], zenith_x, 'an elevation of 90 is the zenith column'
  atest_equal, ccd[0, 1], zenith_y, 'an elevation of 90 is the zenith row'

  ccd = aurorax_ccd_contour(skymap, constant_elevation = 60)
  atest_true, median(abs(skymap.full_elevation[ccd[*, 0], ccd[*, 1]] - 60)) lt 6, 'an elevation contour lies on pixels of that elevation'

  ccd = aurorax_ccd_contour(skymap, constant_azimuth = 45)
  atest_true, median(abs(skymap.full_azimuth[ccd[*, 0], ccd[*, 1]] - 45)) lt 15, 'an azimuth contour lies on pixels of that azimuth'
  atest_true, max(ccd[*, 1]) gt zenith_y + 3, 'an azimuth of 45 goes up (north) from the zenith'

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- points outside the field of view'
  ; -----------------------------------------------------------
  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat, corner_lat], contour_lons = [inside_lon, corner_lon], altitude_km = 110)
  atest_n_elements, ccd, 2, 'a point outside the field of view is removed'
  atest_equal, ccd[0, 0], 9, 'the point inside is kept'

  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat, corner_lat], contour_lons = [inside_lon, corner_lon], altitude_km = 110, /keep_edge_cases)
  atest_n_elements, ccd, 4, 'keep_edge_cases keeps the point outside the field of view'

  atest_note, 'the next call prints a "could not obtain any CCD coordinates" error -- that output is expected'
  atest_null, aurorax_ccd_contour(skymap, contour_lats = [corner_lat], contour_lons = [corner_lon], altitude_km = 110), 'a contour with no points in the field of view returns !null'

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- magnetic contours'
  ; -----------------------------------------------------------
  ; point AACGM at the coefficient files in this checkout
  repo_root = file_dirname(file_dirname(file_dirname(routine_filepath('aurorax_test_ccd_contour'))))
  aacgm_dir = filepath('aacgm', root_dir = filepath('libs', root_dir = repo_root))
  setenv, 'AACGM_v2_DAT_PREFIX=' + filepath('aacgm_coeffs-14-', root_dir = filepath('coeffs', root_dir = aacgm_dir))
  setenv, 'IGRF_COEFFS=' + filepath('magmodel_1590-2025.txt', root_dir = aacgm_dir)

  ; the magnetic coordinates of the two points in the field of view
  !null = aacgm_v2_setdatetime(2020, 1, 1)
  mag_pos = cnvcoord_v2(transpose([[inside_lat, 60.5], [inside_lon, -98.4], [110.0, 110.0]]))
  mag_lats = reform(mag_pos[0, *])
  mag_lons = reform(mag_pos[1, *])

  ccd_geo = aurorax_ccd_contour(skymap, contour_lats = [inside_lat, 60.5], contour_lons = [inside_lon, -98.4], altitude_km = 110)
  ccd = aurorax_ccd_contour(skymap, contour_lats = mag_lats, contour_lons = mag_lons, altitude_km = 110, /mag, aacgm_date = '2020-01-01')
  atest_n_elements, ccd, 4, 'a custom magnetic contour gives one x and one y per point'
  atest_true, array_equal(ccd, ccd_geo), 'a custom magnetic contour lands on the pixels of its geographic position'
  atest_equal, mag_lats[0], mag_pos[0, 0], 'the input contour is not changed'

  ccd = aurorax_ccd_contour(skymap, contour_lats = mag_lats[0], contour_lons = mag_lons[0], altitude_km = 110, /mag, aacgm_date = '2020-01-01')
  atest_equal, ccd[0, 0], 9, 'a single magnetic point lands on the middle column'

  ccd = aurorax_ccd_contour(skymap, constant_lat = mag_lats[0], altitude_km = 110, /mag, aacgm_date = '2020-01-01')
  atest_true, n_elements(ccd) gt 0, 'a line of constant magnetic latitude through the field of view gives points'
end
