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
; Tests for aurorax_map_footprint_to_altitude(), which maps footprints along the
; field line from one altitude to another using AACGM. Offline, but needs the AACGM
; coefficient files bundled in libs/aacgm.

pro aurorax_test_map_footprint_to_altitude
  compile_opt idl2

  ; point AACGM at the coefficient files in this checkout
  repo_root = file_dirname(file_dirname(file_dirname(routine_filepath('aurorax_test_map_footprint_to_altitude'))))
  aacgm_dir = filepath('aacgm', root_dir = filepath('libs', root_dir = repo_root))
  setenv, 'AACGM_v2_DAT_PREFIX=' + filepath('aacgm_coeffs-14-', root_dir = filepath('coeffs', root_dir = aacgm_dir))
  setenv, 'IGRF_COEFFS=' + filepath('magmodel_1590-2025.txt', root_dir = aacgm_dir)

  ; -----------------------------------------------------------
  atest_suite, 'map footprint to altitude -- known value'
  ; -----------------------------------------------------------
  mapped = aurorax_map_footprint_to_altitude([65.0d], [-95.0d], 100.0, 230.0, aacgm_date = '2020-01-01')
  atest_has_tag, mapped, 'lats', 'the result has a lats tag'
  atest_has_tag, mapped, 'lons', 'the result has a lons tag'
  atest_close, mapped.lats[0], 64.866d, 0.005d, 'latitude at 230 km of a 100 km footprint at 65 N'
  atest_close, mapped.lons[0], -94.980d, 0.005d, 'longitude at 230 km of a 100 km footprint at 95 W'

  ; -----------------------------------------------------------
  atest_suite, 'map footprint to altitude -- invariants'
  ; -----------------------------------------------------------
  mapped = aurorax_map_footprint_to_altitude([65.0d, 70.0d], [-95.0d, 179.99d], 150.0, 150.0, aacgm_date = '2020-01-01')
  atest_n_elements, mapped.lats, 2, 'one output latitude per input'
  atest_close, mapped.lats[1], 70.0d, 1d-9, 'the same altitude leaves the latitude unchanged'
  atest_close, mapped.lons[1], 179.99d, 1d-9, 'the same altitude leaves the longitude unchanged'

  up = aurorax_map_footprint_to_altitude([65.0d], [-95.0d], 100.0, 230.0, aacgm_date = '2020-01-01')
  down = aurorax_map_footprint_to_altitude(up.lats, up.lons, 230.0, 100.0, aacgm_date = '2020-01-01')
  atest_close, down.lats[0], 65.0d, 1d-3, 'mapping up and back down returns the latitude'
  atest_close, down.lons[0], -95.0d, 1d-3, 'mapping up and back down returns the longitude'

  mapped = aurorax_map_footprint_to_altitude([65.0d, !values.d_nan], [-95.0d, -95.0d], 100.0, 230.0, aacgm_date = '2020-01-01')
  atest_true, finite(mapped.lats[0]), 'a real point next to a NaN is still mapped'
  atest_false, finite(mapped.lats[1]), 'a NaN point stays NaN'

  ; -----------------------------------------------------------
  atest_suite, 'map footprint to altitude -- input checks'
  ; -----------------------------------------------------------
  atest_note, 'the next three calls print input errors -- that output is expected'
  atest_null, aurorax_map_footprint_to_altitude([65.0d, 66.0d], [-95.0d], 100.0, 230.0), 'mismatched lengths return !null'
  atest_null, aurorax_map_footprint_to_altitude([65.0d], [-95.0d], 100.0, 2500.0), 'an altitude above 2000 km returns !null'
  atest_null, aurorax_map_footprint_to_altitude([65.0d], [-95.0d], 100.0, 230.0, aacgm_date = '20200101'), 'a badly formatted aacgm_date returns !null'
end
