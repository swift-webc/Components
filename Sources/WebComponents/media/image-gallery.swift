import Constructors
import CSS
import HTML

/// Swipeable images with dots: a scroll-snapping viewport, arrow keys when it
/// has focus. `node()` renders it; pages that fill it in the browser include
/// `script()` and `stylesheet()` and call `window.__wcImageGallery.build`.
public struct ImageGallery:
    Sendable
{
    public static let block =
        "wc-image-gallery"

    public struct Image: Sendable {
        public let src: String
        public let alt: String
        /// Intrinsic size, when known: rendered as `width`/`height`.
        public let width: Int?
        public let height: Int?

        public init(
            src: String,
            alt: String,
            width: Int? = nil,
            height: Int? = nil
        ) {
            self.src = src
            self.alt = alt
            self.width = width
            self.height = height
        }
    }

    let id: String
    let label: String
    let images: [Image]
    let imageClass: String

    public init(
        id: String,
        label: String,
        images: [Image],
        imageClass: String = ""
    ) {
        self.id = id
        self.label = label
        self.images = images
        self.imageClass = imageClass
    }

    private var hasMultipleImages: Bool {
        images.count > 1
    }

    public func node() -> any HTMLNode {
        HTML.div(
            [
                "id": id,
                "class": Self.block,
                "data-image-gallery":
                    hasMultipleImages
                        ? "true"
                        : "false",
                "data-image-gallery-index":
                    "0",
                "aria-label":
                    label,
                "aria-roledescription":
                    "carrousel"
            ]
        ) {
            HTML.div(
                [
                    "class":
                        "\(Self.block)__viewport",
                    "data-image-gallery-viewport":
                        "true",
                    "tabindex":
                        hasMultipleImages
                            ? "0"
                            : "-1"
                ]
            ) {
                for (
                    index,
                    image
                ) in images.enumerated() {
                    HTML.div(
                        [
                            "id":
                                "\(id)-slide-\(index)",
                            "class":
                                "\(Self.block)__slide",
                            "data-image-gallery-slide":
                                "\(index)",
                            "role":
                                "group",
                            "aria-roledescription":
                                "afbeelding",
                            "aria-label":
                                "\(index + 1) van \(images.count)"
                        ]
                    ) {
                        HTML.img(
                            src:
                                image.src,
                            alt:
                                image.alt,
                            Self.attributes(image, imageClass: imageClass)
                        )
                    }
                }
            }

            if hasMultipleImages {
                HTML.div(
                    [
                        "class":
                            "\(Self.block)__dots",
                        "aria-label":
                            label
                    ]
                ) {
                    for index in images.indices {
                        HTML.button(
                            [
                                "type":
                                    "button",
                                "class":
                                    "\(Self.block)__dot",
                                "data-image-gallery-dot":
                                    "\(index)",
                                "aria-controls":
                                    "\(id)-slide-\(index)",
                                "aria-label":
                                    "Toon afbeelding \(index + 1)",
                                "aria-current":
                                    index == 0
                                        ? "true"
                                        : "false"
                            ]
                        ) {}
                    }
                }
            }

            if hasMultipleImages {
                Self.script()
            }
        }
    }

    /// The behaviour, once per page however often it is included. Starts
    /// every gallery in the page; `window.__wcImageGallery.build({ id, label,
    /// images: [{ src, alt }], imageClass })` returns a started one.
    public static func script() -> any HTMLNode {
        HTML.scriptInline(
            """
            (() => {
                if (!window.__wcImageGallery) {
                    const parts = root => ({
                        viewport: root.querySelector(
                            '[data-image-gallery-viewport]'
                        ),
                        slides: Array.from(
                            root.querySelectorAll(
                                '[data-image-gallery-slide]'
                            )
                        ),
                        dots: Array.from(
                            root.querySelectorAll(
                                '[data-image-gallery-dot]'
                            )
                        )
                    });

                    const clamp = (value, minimum, maximum) => {
                        return Math.max(
                            minimum,
                            Math.min(
                                maximum,
                                value
                            )
                        );
                    };

                    const setIndex = (root, requestedIndex) => {
                        const gallery = parts(root);

                        if (!gallery.slides.length) {
                            return;
                        }

                        const index = clamp(
                            requestedIndex,
                            0,
                            gallery.slides.length - 1
                        );

                        root.dataset.imageGalleryIndex =
                            String(index);

                        gallery.dots.forEach(
                            (dot, dotIndex) => {
                                dot.setAttribute(
                                    'aria-current',
                                    dotIndex === index
                                        ? 'true'
                                        : 'false'
                                );
                            }
                        );
                    };

                    const currentIndex = root => {
                        const gallery = parts(root);

                        if (
                            !gallery.viewport
                            || gallery.viewport.clientWidth <= 0
                        ) {
                            return 0;
                        }

                        return clamp(
                            Math.round(
                                gallery.viewport.scrollLeft
                                / gallery.viewport.clientWidth
                            ),
                            0,
                            gallery.slides.length - 1
                        );
                    };

                    const moveTo = (root, requestedIndex) => {
                        const gallery = parts(root);

                        if (
                            !gallery.viewport
                            || !gallery.slides.length
                        ) {
                            return;
                        }

                        const index = clamp(
                            requestedIndex,
                            0,
                            gallery.slides.length - 1
                        );

                        gallery.viewport.scrollTo({
                            left:
                                gallery.slides[index]
                                    .offsetLeft,
                            behavior:
                                window.matchMedia(
                                    '(prefers-reduced-motion: reduce)'
                                ).matches
                                    ? 'auto'
                                    : 'smooth'
                        });

                        setIndex(
                            root,
                            index
                        );
                    };

                    const initialise = root => {
                        if (
                            root.dataset.imageGalleryReady
                            === 'true'
                        ) {
                            return;
                        }

                        const gallery = parts(root);

                        if (!gallery.viewport) {
                            return;
                        }

                        root.dataset.imageGalleryReady =
                            'true';

                        let animationFrame = 0;

                        gallery.viewport.addEventListener(
                            'scroll',
                            () => {
                                window.cancelAnimationFrame(
                                    animationFrame
                                );

                                animationFrame =
                                    window.requestAnimationFrame(
                                        () => {
                                            setIndex(
                                                root,
                                                currentIndex(root)
                                            );
                                        }
                                    );
                            },
                            {
                                passive: true
                            }
                        );

                        setIndex(
                            root,
                            0
                        );
                    };

                    document.addEventListener(
                        'click',
                        event => {
                            const dot =
                                event
                                    .target
                                    .closest(
                                        '[data-image-gallery-dot]'
                                    );

                            if (!dot) {
                                return;
                            }

                            const root =
                                dot.closest(
                                    '[data-image-gallery="true"]'
                                );

                            if (!root) {
                                return;
                            }

                            event.preventDefault();
                            event.stopPropagation();

                            moveTo(
                                root,
                                Number(
                                    dot.dataset
                                        .imageGalleryDot
                                )
                            );
                        }
                    );

                    document.addEventListener(
                        'keydown',
                        event => {
                            if (
                                event.key !== 'ArrowLeft'
                                && event.key !== 'ArrowRight'
                            ) {
                                return;
                            }

                            const viewport =
                                event
                                    .target
                                    .closest(
                                        '[data-image-gallery-viewport]'
                                    );

                            if (!viewport) {
                                return;
                            }

                            const root =
                                viewport.closest(
                                    '[data-image-gallery="true"]'
                                );

                            if (!root) {
                                return;
                            }

                            event.preventDefault();

                            const direction =
                                event.key === 'ArrowRight'
                                    ? 1
                                    : -1;

                            moveTo(
                                root,
                                currentIndex(root)
                                    + direction
                            );
                        }
                    );

                    const element = (name, attributes, children = []) => {
                        const node = document.createElement(name);

                        Object.entries(attributes).forEach(
                            ([key, value]) => node.setAttribute(key, value)
                        );
                        node.append(...children);

                        return node;
                    };

                    // the same markup as `ImageGallery.node()`
                    const build = ({ id, label, images, imageClass = '' }) => {
                        const multiple = images.length > 1;
                        const slides = images.map(
                            (image, index) => element(
                                'div',
                                {
                                    id: `${id}-slide-${index}`,
                                    class: '\(block)__slide',
                                    'data-image-gallery-slide': index,
                                    role: 'group',
                                    'aria-roledescription': 'afbeelding',
                                    'aria-label': `${index + 1} van ${images.length}`
                                },
                                [
                                    element('img', {
                                        src: image.src,
                                        alt: image.alt,
                                        class: `\(block)__image ${imageClass}`,
                                        loading: 'lazy',
                                        decoding: 'async',
                                        draggable: 'false'
                                    })
                                ]
                            )
                        );
                        const children = [
                            element(
                                'div',
                                {
                                    class: '\(block)__viewport',
                                    'data-image-gallery-viewport': 'true',
                                    tabindex: multiple ? '0' : '-1'
                                },
                                slides
                            )
                        ];

                        if (multiple) {
                            children.push(
                                element(
                                    'div',
                                    {
                                        class: '\(block)__dots',
                                        'aria-label': label
                                    },
                                    images.map(
                                        (image, index) => element('button', {
                                            type: 'button',
                                            class: '\(block)__dot',
                                            'data-image-gallery-dot': index,
                                            'aria-controls': `${id}-slide-${index}`,
                                            'aria-label': `Toon afbeelding ${index + 1}`,
                                            'aria-current': index === 0 ? 'true' : 'false'
                                        })
                                    )
                                )
                            );
                        }

                        const root = element(
                            'div',
                            {
                                id,
                                class: '\(block)',
                                'data-image-gallery': multiple ? 'true' : 'false',
                                'data-image-gallery-index': '0',
                                'aria-label': label,
                                'aria-roledescription': 'carrousel'
                            },
                            children
                        );

                        if (multiple) {
                            initialise(root);
                        }

                        return root;
                    };

                    window.__wcImageGallery = {
                        initialise,
                        build
                    };
                }

                document
                    .querySelectorAll(
                        '[data-image-gallery="true"]'
                    )
                    .forEach(
                        window
                            .__wcImageGallery
                            .initialise
                    );
            })();
            """
        )
    }

    public static func stylesheet() -> CSSStyleSheet {
        let root =
            ".\(block)"

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    CSS.decl(
                        "position",
                        "relative"
                    ),
                    CSS.decl(
                        "width",
                        "100%"
                    ),
                    CSS.decl(
                        "height",
                        "100%"
                    ),
                    CSS.decl(
                        "min-width",
                        "0"
                    ),
                    CSS.decl(
                        "overflow",
                        "hidden"
                    ),
                    CSS.decl(
                        "background",
                        "#fff"
                    )
                ),

                CSS.rule(
                    "\(root)__viewport",
                    CSS.decl(
                        "display",
                        "flex"
                    ),
                    CSS.decl(
                        "width",
                        "100%"
                    ),
                    CSS.decl(
                        "height",
                        "100%"
                    ),
                    CSS.decl(
                        "overflow-x",
                        "auto"
                    ),
                    CSS.decl(
                        "overflow-y",
                        "hidden"
                    ),
                    CSS.decl(
                        "scroll-snap-type",
                        "x mandatory"
                    ),
                    CSS.decl(
                        "overscroll-behavior-x",
                        "contain"
                    ),
                    CSS.decl(
                        "scrollbar-width",
                        "none"
                    ),
                    CSS.decl(
                        "-ms-overflow-style",
                        "none"
                    ),
                    CSS.decl(
                        "touch-action",
                        "pan-x pan-y"
                    )
                ),

                CSS.rule(
                    "\(root)__viewport::-webkit-scrollbar",
                    CSS.decl(
                        "display",
                        "none"
                    )
                ),

                CSS.rule(
                    "\(root)__slide",
                    CSS.decl(
                        "display",
                        "grid"
                    ),
                    CSS.decl(
                        "place-items",
                        "center"
                    ),
                    CSS.decl(
                        "flex",
                        "0 0 100%"
                    ),
                    CSS.decl(
                        "width",
                        "100%"
                    ),
                    CSS.decl(
                        "height",
                        "100%"
                    ),
                    CSS.decl(
                        "min-width",
                        "100%"
                    ),
                    CSS.decl(
                        "scroll-snap-align",
                        "start"
                    ),
                    CSS.decl(
                        "scroll-snap-stop",
                        "always"
                    )
                ),

                CSS.rule(
                    "\(root)__image",
                    CSS.decl(
                        "user-select",
                        "none"
                    ),
                    CSS.decl(
                        "-webkit-user-drag",
                        "none"
                    )
                ),

                CSS.rule(
                    "\(root)__dots",
                    CSS.decl(
                        "position",
                        "absolute"
                    ),
                    CSS.decl(
                        "left",
                        "50%"
                    ),
                    CSS.decl(
                        "bottom",
                        ".55rem"
                    ),
                    CSS.decl(
                        "z-index",
                        "3"
                    ),
                    CSS.decl(
                        "display",
                        "flex"
                    ),
                    CSS.decl(
                        "gap",
                        "0"
                    ),
                    CSS.decl(
                        "padding",
                        "0 .2rem"
                    ),
                    CSS.decl(
                        "border-radius",
                        "999px"
                    ),
                    CSS.decl(
                        "background",
                        "rgba(255,255,255,.88)"
                    ),
                    CSS.decl(
                        "box-shadow",
                        "0 2px 10px rgba(15,23,42,.14)"
                    ),
                    CSS.decl(
                        "transform",
                        "translateX(-50%)"
                    )
                ),

                // the button is the 24px target; the visible dot is its
                // `::before` and can stay small
                CSS.rule(
                    "\(root)__dot",
                    CSS.decl(
                        "display",
                        "inline-grid"
                    ),
                    CSS.decl(
                        "place-items",
                        "center"
                    ),
                    CSS.decl(
                        "min-width",
                        "24px"
                    ),
                    CSS.decl(
                        "height",
                        "24px"
                    ),
                    CSS.decl(
                        "padding",
                        "0"
                    ),
                    CSS.decl(
                        "border",
                        "0"
                    ),
                    CSS.decl(
                        "border-radius",
                        "999px"
                    ),
                    CSS.decl(
                        "background",
                        "transparent"
                    ),
                    CSS.decl(
                        "cursor",
                        "pointer"
                    )
                ),

                CSS.rule(
                    "\(root)__dot::before",
                    CSS.decl(
                        "content",
                        "\"\""
                    ),
                    CSS.decl(
                        "box-sizing",
                        "border-box"
                    ),
                    CSS.decl(
                        "width",
                        ".48rem"
                    ),
                    CSS.decl(
                        "height",
                        ".48rem"
                    ),
                    // drawn in forced colors, where backgrounds are dropped
                    CSS.decl(
                        "border",
                        "1px solid transparent"
                    ),
                    CSS.decl(
                        "border-radius",
                        "999px"
                    ),
                    CSS.decl(
                        "background",
                        "rgba(15,23,42,.28)"
                    )
                ),

                CSS.rule(
                    "\(root)__dot[aria-current=\"true\"]::before",
                    CSS.decl(
                        "width",
                        "1.15rem"
                    ),
                    CSS.decl(
                        "background",
                        "var(--accent, #0081f8)"
                    )
                ),

                CSS.rule(
                    "\(root)__dot:focus-visible",
                    CSS.decl(
                        "outline",
                        "3px solid var(--focus-ring, var(--accent, #0081f8))"
                    ),
                    CSS.decl(
                        "outline-offset",
                        "0"
                    )
                )
            ]
        )
    }
}

extension ImageGallery {
    /// An image's attributes: lazy, async, and its size when known.
    static func attributes(
        _ image: Image,
        imageClass: String
    ) -> HTMLAttribute {
        var attributes: HTMLAttribute = [
            "class": "\(block)__image \(imageClass)",
            "loading": "lazy",
            "decoding": "async",
            "draggable": "false",
        ]
        if let width = image.width, let height = image.height {
            attributes.merge(["width": String(width), "height": String(height)])
        }
        return attributes
    }
}
