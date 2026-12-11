def parse_limit(params, default=200, maximum=1000):
    try:
        value = int(params.get("limit", default))
    except (TypeError, ValueError):
        value = default
    return max(1, min(value, maximum))


def filter_by_site(qs, params, field="site"):
    """Filtre par ?site=<id> ou ?site=<nom>."""
    site = params.get("site")
    if not site:
        return qs
    if str(site).isdigit():
        return qs.filter(**{f"{field}__pk": int(site)})
    return qs.filter(**{f"{field}__nom": site})
