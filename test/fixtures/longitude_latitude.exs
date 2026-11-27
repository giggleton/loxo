# Written by test/support/ground_truth/longitude_latitude.R from PROJ 9.8.1 through R's sf;
# never by hand.
[
  {4326, true},
  {4269, true},
  {4258, true},
  {3857, false},
  {5070, false},
  {27_700, false},
  {2154, false},
  {32_633, false},
  {"+proj=longlat +datum=WGS84 +no_defs", true},
  {"+proj=latlong +ellps=GRS80", true},
  {"+proj=ortho +lon_0=-100 +lat_0=40", false},
  {"+proj=robin", false},
  {"+proj=merc +datum=WGS84", false}
]
