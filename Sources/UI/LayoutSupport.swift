import Firmware

func stackSpacing(axis: StackAxis, firstSize: Size, secondSize: Size, spacing: Int) -> Int {
    if mainAxisExtent(for: firstSize, axis: axis) == 0
        || mainAxisExtent(for: secondSize, axis: axis) == 0
    {
        return 0
    }

    return spacing
}

func mainAxisExtent(for size: Size, axis: StackAxis) -> Int {
    switch axis {
    case .horizontal:
        return size.width
    case .vertical:
        return size.height
    }
}

func crossAxisExtent(for size: Size, axis: StackAxis) -> Int {
    switch axis {
    case .horizontal:
        return size.height
    case .vertical:
        return size.width
    }
}

func childRect(
    axis: StackAxis,
    alignment: StackAlignment,
    containerRect: Rect,
    childSize: Size,
    mainAxisOffset: Int
) -> Rect {
    switch axis {
    case .horizontal:
        return Rect(
            x: containerRect.origin.x + mainAxisOffset,
            y: alignedOrigin(
                alignment: alignment,
                containerOrigin: containerRect.origin.y,
                containerExtent: containerRect.size.height,
                contentExtent: crossAxisExtent(for: childSize, axis: axis)
            ),
            width: childSize.width,
            height: childSize.height
        )
    case .vertical:
        return Rect(
            x: alignedOrigin(
                alignment: alignment,
                containerOrigin: containerRect.origin.x,
                containerExtent: containerRect.size.width,
                contentExtent: crossAxisExtent(for: childSize, axis: axis)
            ),
            y: containerRect.origin.y + mainAxisOffset,
            width: childSize.width,
            height: childSize.height
        )
    }
}

func alignedOrigin(
    alignment: StackAlignment,
    containerOrigin: Int,
    containerExtent: Int,
    contentExtent: Int
) -> Int {
    switch alignment {
    case .leading:
        return containerOrigin
    case .center:
        return containerOrigin + max(0, (containerExtent - contentExtent) / 2)
    case .trailing:
        return containerOrigin + max(0, containerExtent - contentExtent)
    }
}

func alignedHorizontalOrigin(
    alignment: HorizontalAlignment,
    containerOrigin: Int,
    containerExtent: Int,
    contentExtent: Int
) -> Int {
    switch alignment {
    case .leading:
        return containerOrigin
    case .center:
        return containerOrigin + max(0, (containerExtent - contentExtent) / 2)
    case .trailing:
        return containerOrigin + max(0, containerExtent - contentExtent)
    }
}

func alignedVerticalOrigin(
    alignment: VerticalAlignment,
    containerOrigin: Int,
    containerExtent: Int,
    contentExtent: Int
) -> Int {
    switch alignment {
    case .top:
        return containerOrigin
    case .center:
        return containerOrigin + max(0, (containerExtent - contentExtent) / 2)
    case .bottom:
        return containerOrigin + max(0, containerExtent - contentExtent)
    }
}

func alignedRect(containerRect: Rect, contentSize: Size, alignment: ViewAlignment) -> Rect {
    Rect(
        x: alignedHorizontalOrigin(
            alignment: alignment.horizontal,
            containerOrigin: containerRect.origin.x,
            containerExtent: containerRect.size.width,
            contentExtent: contentSize.width
        ),
        y: alignedVerticalOrigin(
            alignment: alignment.vertical,
            containerOrigin: containerRect.origin.y,
            containerExtent: containerRect.size.height,
            contentExtent: contentSize.height
        ),
        width: contentSize.width,
        height: contentSize.height
    )
}

extension Rect {
    func contains(_ point: Point) -> Bool {
        point.x >= origin.x
            && point.x < origin.x + size.width
            && point.y >= origin.y
            && point.y < origin.y + size.height
    }
}
