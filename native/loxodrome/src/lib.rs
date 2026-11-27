//! The NIF behind `Loxodrome.Native`.
//!
//! Every function here must return an error term for a point or a coordinate system it cannot
//! handle rather than panic: Rustler turns a panic into a raise, but a panic on a caller's input
//! is a bug.

use proj4rs::errors::Error;
use proj4rs::proj::Proj;
use proj4rs::transform::transform;
use rustler::{Atom, Resource, ResourceArc};

mod atoms {
    rustler::atoms! {
        unknown_epsg_code,
        needs_datum_grid,
        invalid_definition,
    }
}

/// A coordinate system read once, so a caller projecting many batches reads it once.
struct CoordinateSystem {
    projection: Proj,
}

#[rustler::resource_impl]
impl Resource for CoordinateSystem {}

/// Why a coordinate system could not be read, and proj4rs' own words for it.
type Refusal = (Atom, String);

/// How a system was named, which decides what proj4rs finding no projection means: no such code,
/// or a proj string naming a projection it does not have.
#[derive(Clone, Copy)]
enum Named {
    ByCode,
    ByString,
}

/// A system's refusal by its kind: no such code, a datum shift needing a grid file proj4rs cannot
/// read, or anything else in the definition.
fn refusal(error: &Error, named: Named) -> Refusal {
    let kind = match (error, named) {
        (Error::ProjectionNotFound, Named::ByCode) => atoms::unknown_epsg_code(),
        (
            Error::NadGridNotAvailable | Error::NadGridParentNotFound | Error::GridFileNotFound(_),
            _,
        ) => atoms::needs_datum_grid(),
        _ => atoms::invalid_definition(),
    };
    (kind, error.to_string())
}

fn read(
    projection: Result<Proj, Error>,
    named: Named,
) -> Result<ResourceArc<CoordinateSystem>, Refusal> {
    projection
        .map(|projection| ResourceArc::new(CoordinateSystem { projection }))
        .map_err(|error| refusal(&error, named))
}

/// The crate's own version, so a caller can see which build of the NIF is loaded.
#[rustler::nif]
fn crate_version() -> &'static str {
    env!("CARGO_PKG_VERSION")
}

/// The coordinate system an EPSG code names, from the EPSG table proj4rs carries.
#[rustler::nif]
fn coordinate_system_from_epsg(code: u32) -> Result<ResourceArc<CoordinateSystem>, Refusal> {
    match u16::try_from(code) {
        Ok(code) => read(Proj::from_epsg_code(code), Named::ByCode),
        Err(_too_large) => Err((
            atoms::unknown_epsg_code(),
            "Projection not found".to_string(),
        )),
    }
}

/// The coordinate system a proj string defines.
#[rustler::nif]
fn coordinate_system_from_proj_string(
    definition: String,
) -> Result<ResourceArc<CoordinateSystem>, Refusal> {
    read(Proj::from_proj_string(&definition), Named::ByString)
}

/// Whether a coordinate system is longitude and latitude, its positions in degrees.
#[rustler::nif]
fn longitude_latitude(system: ResourceArc<CoordinateSystem>) -> bool {
    system.projection.is_latlong()
}

/// One point carried from `from` to `to`, in degrees where a system is longitude and latitude, or
/// `None` where it does not project, as a point beyond an orthographic projection's horizon does
/// not, or projects to something not finite.
fn projected(from: &Proj, to: &Proj, (x_position, y_position): (f64, f64)) -> Option<(f64, f64)> {
    let mut point = if from.is_latlong() {
        (x_position.to_radians(), y_position.to_radians(), 0.0)
    } else {
        (x_position, y_position, 0.0)
    };
    transform(from, to, &mut point).ok()?;
    let (x_projected, y_projected) = if to.is_latlong() {
        (point.0.to_degrees(), point.1.to_degrees())
    } else {
        (point.0, point.1)
    };
    (x_projected.is_finite() && y_projected.is_finite()).then_some((x_projected, y_projected))
}

fn project_points(
    from: &CoordinateSystem,
    to: &CoordinateSystem,
    points: Vec<(f64, f64)>,
) -> Vec<Option<(f64, f64)>> {
    points
        .into_iter()
        .map(|point| projected(&from.projection, &to.projection, point))
        .collect()
}

/// Each point carried from `from` to `to`, in order, on the calling scheduler: for batches short
/// enough to finish well inside a millisecond.
#[rustler::nif]
fn project(
    from: ResourceArc<CoordinateSystem>,
    to: ResourceArc<CoordinateSystem>,
    points: Vec<(f64, f64)>,
) -> Vec<Option<(f64, f64)>> {
    project_points(&from, &to, points)
}

/// `project/3` on a dirty scheduler, for batches long enough to hold a normal one too long.
#[rustler::nif(schedule = "DirtyCpu")]
fn project_dirty(
    from: ResourceArc<CoordinateSystem>,
    to: ResourceArc<CoordinateSystem>,
    points: Vec<(f64, f64)>,
) -> Vec<Option<(f64, f64)>> {
    project_points(&from, &to, points)
}

rustler::init!("Elixir.Loxodrome.Native");
