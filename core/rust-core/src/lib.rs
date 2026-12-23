//! NovaPad Core — Pure, zero-dependency cross-platform gesture state machine,
//! preset registry, capability reporting, and configuration types.

use std::fmt;

pub const VERSION: &str = "2.0.0";

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TouchPoint {
    pub x: f32,
    pub y: f32,
}

impl TouchPoint {
    pub fn distance(&self, other: &TouchPoint) -> f32 {
        let dx = self.x - other.x;
        let dy = self.y - other.y;
        (dx * dx + dy * dy).sqrt()
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TouchContact {
    pub finger_id: u32,
    pub position: TouchPoint,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwipeDirection {
    Left,
    Right,
    Up,
    Down,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EdgeSide {
    Left,
    Right,
}

#[derive(Debug, Clone, PartialEq)]
pub enum GestureEvent {
    MiddleClick,
    MiddleDragBegan,
    MiddleDragMoved { dx: f32, dy: f32 },
    MiddleDragEnded,
    MultiTap { fingers: usize },
    Swipe { fingers: usize, direction: SwipeDirection },
    EdgeSlide { side: EdgeSide, delta_y: f32 },
}

#[derive(Debug, Clone, PartialEq)]
pub struct EngineConfig {
    pub engine_enabled: bool,
    pub edge_sliders_enabled: bool,
    pub edge_width: f32,
    pub edge_sensitivity: f32,
    pub middle_click_enabled: bool,
    pub middle_click_fingers: usize,
    pub middle_drag_enabled: bool,
    pub middle_drag_fingers: usize,
    pub max_tap_duration: f64,
    pub max_tap_movement: f32,
    pub drag_activation_distance: f32,
    pub drag_sensitivity: f32,
    pub swipe_threshold: f32,
}

impl Default for EngineConfig {
    fn default() -> Self {
        Self {
            engine_enabled: true,
            edge_sliders_enabled: true,
            edge_width: 0.08,
            edge_sensitivity: 1.0,
            middle_click_enabled: true,
            middle_click_fingers: 3,
            middle_drag_enabled: true,
            middle_drag_fingers: 3,
            max_tap_duration: 0.28,
            max_tap_movement: 0.04,
            drag_activation_distance: 0.025,
            drag_sensitivity: 1200.0,
            swipe_threshold: 0.14,
        }
    }
}

pub struct GestureRecognizer {
    pub config: EngineConfig,
    session_start_time: Option<f64>,
    peak_fingers: usize,
    start_centroid: Option<TouchPoint>,
    last_centroid: Option<TouchPoint>,
    max_displacement: f32,
    is_middle_dragging: bool,
    swipe_fired: bool,
    active_edge: Option<EdgeSide>,
    last_edge_y: Option<f32>,
}

impl GestureRecognizer {
    pub fn new(config: EngineConfig) -> Self {
        Self {
            config,
            session_start_time: None,
            peak_fingers: 0,
            start_centroid: None,
            last_centroid: None,
            max_displacement: 0.0,
            is_middle_dragging: false,
            swipe_fired: false,
            active_edge: None,
            last_edge_y: None,
        }
    }

    pub fn reset(&mut self) {
        self.session_start_time = None;
        self.peak_fingers = 0;
        self.start_centroid = None;
        self.last_centroid = None;
        self.max_displacement = 0.0;
        self.is_middle_dragging = false;
        self.swipe_fired = false;
        self.active_edge = None;
        self.last_edge_y = None;
    }

    pub fn process(&mut self, timestamp: f64, contacts: &[TouchContact]) -> Vec<GestureEvent> {
        if !self.config.engine_enabled {
            return Vec::new();
        }
        if contacts.is_empty() {
            return self.finalize(timestamp);
        }

        let mut events = Vec::new();
        let n = contacts.len();
        let sum_x: f32 = contacts.iter().map(|c| c.position.x).sum();
        let sum_y: f32 = contacts.iter().map(|c| c.position.y).sum();
        let centroid = TouchPoint {
            x: sum_x / n as f32,
            y: sum_y / n as f32,
        };

        if n == 1 && self.peak_fingers <= 1 {
            let p = contacts[0].position;
            if self.session_start_time.is_none() {
                self.session_start_time = Some(timestamp);
                self.peak_fingers = 1;
                self.start_centroid = Some(p);
                self.last_centroid = Some(p);
                self.max_displacement = 0.0;
                if self.config.edge_sliders_enabled {
                    if p.x <= self.config.edge_width {
                        self.active_edge = Some(EdgeSide::Left);
                        self.last_edge_y = Some(p.y);
                    } else if p.x >= 1.0 - self.config.edge_width {
                        self.active_edge = Some(EdgeSide::Right);
                        self.last_edge_y = Some(p.y);
                    }
                }
                return events;
            }
            if let Some(start) = self.start_centroid {
                self.max_displacement = self.max_displacement.max(p.distance(&start));
            }
            if let (Some(side), Some(prev_y)) = (self.active_edge, self.last_edge_y) {
                let dy = (p.y - prev_y) * self.config.edge_sensitivity;
                if dy.abs() >= 0.008 {
                    events.push(GestureEvent::EdgeSlide { side, delta_y: dy });
                    self.last_edge_y = Some(p.y);
                }
                return events;
            }
            self.last_centroid = Some(p);
            return events;
        }

        self.active_edge = None;
        self.last_edge_y = None;

        if self.session_start_time.is_none() {
            self.session_start_time = Some(timestamp);
        }
        if n > self.peak_fingers {
            self.peak_fingers = n;
            self.start_centroid = Some(centroid);
            self.last_centroid = Some(centroid);
            self.max_displacement = 0.0;
            self.swipe_fired = false;
        }

        let start = self.start_centroid.unwrap_or(centroid);
        let prev = self.last_centroid.unwrap_or(centroid);
        let total_dx = centroid.x - start.x;
        let total_dy = centroid.y - start.y;
        let total_dist = (total_dx * total_dx + total_dy * total_dy).sqrt();
        self.max_displacement = self.max_displacement.max(total_dist);

        let dx = centroid.x - prev.x;
        let dy = centroid.y - prev.y;
        self.last_centroid = Some(centroid);

        if self.config.middle_drag_enabled
            && n == self.config.middle_drag_fingers
            && self.peak_fingers == self.config.middle_drag_fingers
        {
            if !self.is_middle_dragging && total_dist >= self.config.drag_activation_distance {
                self.is_middle_dragging = true;
                events.push(GestureEvent::MiddleDragBegan);
            }
            if self.is_middle_dragging && (dx.abs() > 0.0005 || dy.abs() > 0.0005) {
                events.push(GestureEvent::MiddleDragMoved {
                    dx: dx * self.config.drag_sensitivity,
                    dy: -dy * self.config.drag_sensitivity,
                });
            }
            return events;
        }

        if !self.swipe_fired && n >= 3 && total_dist >= self.config.swipe_threshold {
            let direction = if total_dx.abs() >= total_dy.abs() {
                if total_dx > 0.0 {
                    SwipeDirection::Right
                } else {
                    SwipeDirection::Left
                }
            } else if total_dy > 0.0 {
                SwipeDirection::Up
            } else {
                SwipeDirection::Down
            };
            self.swipe_fired = true;
            events.push(GestureEvent::Swipe {
                fingers: self.peak_fingers,
                direction,
            });
        }

        events
    }

    fn finalize(&mut self, timestamp: f64) -> Vec<GestureEvent> {
        let mut events = Vec::new();
        let start = self.session_start_time;
        let peak = self.peak_fingers;
        let disp = self.max_displacement;
        let dragging = self.is_middle_dragging;
        let edge = self.active_edge.is_some();
        let swiped = self.swipe_fired;
        self.reset();

        let Some(start_t) = start else {
            return events;
        };
        if dragging {
            events.push(GestureEvent::MiddleDragEnded);
            return events;
        }
        if edge {
            return events;
        }

        let duration = timestamp - start_t;
        if !swiped
            && peak >= 2
            && duration <= self.config.max_tap_duration
            && disp <= self.config.max_tap_movement
        {
            events.push(GestureEvent::MultiTap { fingers: peak });
            if self.config.middle_click_enabled && peak == self.config.middle_click_fingers {
                events.push(GestureEvent::MiddleClick);
            }
        }
        events
    }
}

#[derive(Debug, Clone)]
pub struct CapabilityStatus {
    pub name: &'static str,
    pub supported: bool,
    pub detail: String,
}

impl fmt::Display for CapabilityStatus {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let mark = if self.supported { "SUPPORTED" } else { "UNAVAILABLE" };
        write!(f, "[{}] {} — {}", mark, self.name, self.detail)
    }
}

#[derive(Debug, Clone)]
pub struct PresetSummary {
    pub id: &'static str,
    pub name: &'static str,
    pub description: &'static str,
}

pub fn built_in_presets() -> Vec<PresetSummary> {
    vec![
        PresetSummary {
            id: "default-pro",
            name: "Default Pro",
            description: "Balanced edge sliders, 3-finger middle-click & drag, 4-finger window snapping",
        },
        PresetSummary {
            id: "creator-media",
            name: "Creator & Media",
            description: "High-sensitivity brightness/volume edge sliders and quick media gestures",
        },
        PresetSummary {
            id: "cad-3d",
            name: "CAD / 3D Studio",
            description: "Instant 3-finger middle-drag orbit & zero-acceleration linear scroll",
        },
        PresetSummary {
            id: "minimal-dev",
            name: "Minimal Developer",
            description: "Clean middle-click tabs, fast tiling swipes, zero accidental edge triggers",
        },
    ]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn three_finger_tap_emits_middle_click() {
        let mut r = GestureRecognizer::new(EngineConfig::default());
        let contacts = [
            TouchContact { finger_id: 1, position: TouchPoint { x: 0.4, y: 0.5 } },
            TouchContact { finger_id: 2, position: TouchPoint { x: 0.5, y: 0.5 } },
            TouchContact { finger_id: 3, position: TouchPoint { x: 0.6, y: 0.5 } },
        ];
        assert!(r.process(1.0, &contacts).is_empty());
        let ev = r.process(1.12, &[]);
        assert_eq!(ev, vec![GestureEvent::MultiTap { fingers: 3 }, GestureEvent::MiddleClick]);
    }

    #[test]
    fn three_finger_drag_lifecycle() {
        let mut cfg = EngineConfig::default();
        cfg.drag_activation_distance = 0.02;
        let mut r = GestureRecognizer::new(cfg);
        let c1 = [
            TouchContact { finger_id: 1, position: TouchPoint { x: 0.4, y: 0.5 } },
            TouchContact { finger_id: 2, position: TouchPoint { x: 0.5, y: 0.5 } },
            TouchContact { finger_id: 3, position: TouchPoint { x: 0.6, y: 0.5 } },
        ];
        let c2 = [
            TouchContact { finger_id: 1, position: TouchPoint { x: 0.46, y: 0.5 } },
            TouchContact { finger_id: 2, position: TouchPoint { x: 0.56, y: 0.5 } },
            TouchContact { finger_id: 3, position: TouchPoint { x: 0.66, y: 0.5 } },
        ];
        assert!(r.process(2.0, &c1).is_empty());
        let ev = r.process(2.08, &c2);
        assert_eq!(ev.len(), 2);
        assert_eq!(ev[0], GestureEvent::MiddleDragBegan);
        assert_eq!(r.process(2.15, &[]), vec![GestureEvent::MiddleDragEnded]);
    }

    #[test]
    fn four_finger_swipe_left() {
        let mut r = GestureRecognizer::new(EngineConfig::default());
        let start: Vec<TouchContact> = (0..4)
            .map(|i| TouchContact {
                finger_id: i,
                position: TouchPoint { x: 0.60 + i as f32 * 0.03, y: 0.5 },
            })
            .collect();
        let moved: Vec<TouchContact> = (0..4)
            .map(|i| TouchContact {
                finger_id: i,
                position: TouchPoint { x: 0.35 + i as f32 * 0.03, y: 0.5 },
            })
            .collect();
        let _ = r.process(3.0, &start);
        assert_eq!(
            r.process(3.1, &moved),
            vec![GestureEvent::Swipe { fingers: 4, direction: SwipeDirection::Left }]
        );
    }

    #[test]
    fn edge_slide_left_and_no_tap_on_release() {
        let mut r = GestureRecognizer::new(EngineConfig::default());
        let _ = r.process(4.0, &[TouchContact { finger_id: 1, position: TouchPoint { x: 0.02, y: 0.3 } }]);
        let ev = r.process(4.05, &[TouchContact { finger_id: 1, position: TouchPoint { x: 0.02, y: 0.4 } }]);
        assert_eq!(ev.len(), 1);
        assert!(r.process(4.1, &[]).is_empty());
    }

    #[test]
    fn disabled_engine_is_silent() {
        let mut cfg = EngineConfig::default();
        cfg.engine_enabled = false;
        let mut r = GestureRecognizer::new(cfg);
        let c = [TouchContact { finger_id: 1, position: TouchPoint { x: 0.02, y: 0.3 } }];
        assert!(r.process(1.0, &c).is_empty());
        assert!(r.process(1.1, &[]).is_empty());
    }
}
