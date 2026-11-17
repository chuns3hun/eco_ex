from django.db.models import Q
from django.utils import timezone


def get_current_price(timesale, now=None):
    """타임세일의 지금 가격을 계산한다. (DB에 저장하지 않음)

    현재 가격 = start_price - drop_per_hour × 지난 시간(시간 단위, 내림)
    - min_price 아래로는 내려가지 않는다.
    - start_at 전이면 start_price 그대로다.
    - deadline 이후에는 deadline 시점의 가격에서 멈춘다.
    """
    if now is None:
        now = timezone.now()

    if now <= timesale.start_at:
        return timesale.start_price

    end = min(now, timesale.deadline)
    hours = int((end - timesale.start_at).total_seconds() // 3600)
    price = timesale.start_price - timesale.drop_per_hour * hours
    return max(timesale.min_price, price)


def on_sale(materials, now=None):
    """판매 중인 자재만 거른다: 수량이 남아 있고, 정가이거나 마감 전인 타임세일.
    자재 목록(#6)과 판매자 프로필의 판매 중 자재 수(#18)가 같이 쓴다.
    """
    if now is None:
        now = timezone.now()
    return (
        materials
        .filter(quantity__gt=0)
        .filter(Q(sale_type='FIXED') | Q(timesale__deadline__gt=now))
    )
