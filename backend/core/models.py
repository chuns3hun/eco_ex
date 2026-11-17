from django.db import models
from django.db.models import F, Q


class CompanyMember(models.Model):
    company_id = models.AutoField(primary_key=True)
    company_name = models.CharField(max_length=100)
    business_number = models.CharField(max_length=10, unique=True)
    manager_name = models.CharField(max_length=50)
    industry = models.CharField(max_length=50, null=True, blank=True)
    email = models.EmailField(max_length=100, unique=True)
    password_hash = models.CharField(max_length=255)

    class Meta:
        db_table = 'company_member'

    @property
    def is_authenticated(self):
        return True

    def __str__(self):
        return self.company_name


class IndividualMember(models.Model):
    individual_id = models.AutoField(primary_key=True)
    name = models.CharField(max_length=50)
    interest_region = models.CharField(max_length=50, null=True, blank=True)
    interest_category = models.CharField(max_length=20, null=True, blank=True)
    email = models.EmailField(max_length=100, unique=True)
    password_hash = models.CharField(max_length=255)

    class Meta:
        db_table = 'individual_member'

    @property
    def is_authenticated(self):
        return True

    def __str__(self):
        return self.name


class Material(models.Model):
    CATEGORY_CHOICES = [
        ('목재', '목재'),
        ('금속', '금속'),
        ('가전', '가전'),
        ('가구', '가구'),
        ('물류', '물류'),
    ]
    GRADE_CHOICES = [('A', 'A'), ('B', 'B'), ('C', 'C')]
    SALE_TYPE_CHOICES = [('FIXED', '정가'), ('TIMESALE', '타임세일')]

    material_id = models.AutoField(primary_key=True)
    seller_company = models.ForeignKey(
        CompanyMember, on_delete=models.PROTECT, related_name='materials'
    )
    name = models.CharField(max_length=100)
    category = models.CharField(max_length=20, choices=CATEGORY_CHOICES)
    condition_grade = models.CharField(
        max_length=1, choices=GRADE_CHOICES, null=True, blank=True
    )
    sale_type = models.CharField(max_length=10, choices=SALE_TYPE_CHOICES)
    quantity = models.IntegerField()
    weight_kg = models.DecimalField(max_digits=8, decimal_places=2)
    origin_price = models.IntegerField(null=True, blank=True)
    price = models.IntegerField(null=True, blank=True)
    photo = models.CharField(max_length=255)
    pickup_location = models.CharField(max_length=255)

    class Meta:
        db_table = 'material'
        indexes = [models.Index(fields=['category'], name='idx_material_category')]
        constraints = [
            models.CheckConstraint(
                condition=Q(category__in=['목재', '금속', '가전', '가구', '물류']),
                name='ck_material_category',
            ),
            models.CheckConstraint(
                condition=Q(condition_grade__isnull=True)
                | Q(condition_grade__in=['A', 'B', 'C']),
                name='ck_material_grade',
            ),
            models.CheckConstraint(
                condition=Q(sale_type__in=['FIXED', 'TIMESALE']),
                name='ck_material_sale_type',
            ),
            models.CheckConstraint(
                condition=Q(sale_type='TIMESALE') | Q(price__isnull=False),
                name='ck_material_fixed_price',
            ),
            models.CheckConstraint(condition=Q(quantity__gte=0), name='ck_material_quantity'),
            models.CheckConstraint(condition=Q(weight_kg__gt=0), name='ck_material_weight'),
            models.CheckConstraint(
                condition=Q(price__isnull=True) | Q(price__gte=0),
                name='ck_material_price',
            ),
            models.CheckConstraint(
                condition=Q(origin_price__isnull=True) | Q(origin_price__gte=0),
                name='ck_material_origin',
            ),
        ]

    def __str__(self):
        return self.name


class TimeSale(models.Model):
    timesale_id = models.AutoField(primary_key=True)
    material = models.OneToOneField(
        Material, on_delete=models.PROTECT, related_name='timesale'
    )
    start_price = models.IntegerField()
    min_price = models.IntegerField()
    drop_per_hour = models.IntegerField()
    start_at = models.DateTimeField()
    deadline = models.DateTimeField()

    class Meta:
        db_table = 'timesale'
        indexes = [models.Index(fields=['deadline'], name='idx_timesale_deadline')]
        constraints = [
            models.CheckConstraint(
                condition=Q(min_price__gte=0) & Q(min_price__lte=F('start_price')),
                name='ck_timesale_price',
            ),
            models.CheckConstraint(condition=Q(drop_per_hour__gt=0), name='ck_timesale_drop'),
            models.CheckConstraint(
                condition=Q(deadline__gt=F('start_at')), name='ck_timesale_period'
            ),
        ]


class PickupSlot(models.Model):
    pickup_id = models.AutoField(primary_key=True)
    material = models.ForeignKey(
        Material, on_delete=models.PROTECT, related_name='pickup_slots'
    )
    pickup_time = models.DateTimeField()

    class Meta:
        db_table = 'pickup_slot'
        constraints = [
            models.UniqueConstraint(
                fields=['material', 'pickup_time'], name='uq_slot_material_time'
            ),
        ]


class Order(models.Model):
    STATUS_CHOICES = [
        ('WAITING', '대기'),
        ('PICKING_UP', '수거 중'),
        ('COMPLETED', '수거 완료'),
    ]

    order_id = models.AutoField(primary_key=True)
    material = models.ForeignKey(
        Material, on_delete=models.PROTECT, related_name='orders'
    )
    pickup = models.OneToOneField(
        PickupSlot, on_delete=models.PROTECT, related_name='order'
    )
    buyer_company = models.ForeignKey(
        CompanyMember, on_delete=models.PROTECT, null=True, blank=True,
        related_name='orders',
    )
    buyer_individual = models.ForeignKey(
        IndividualMember, on_delete=models.PROTECT, null=True, blank=True,
        related_name='orders',
    )
    quantity = models.IntegerField()
    order_price = models.IntegerField()
    order_status = models.CharField(
        max_length=20, choices=STATUS_CHOICES, default='WAITING'
    )
    ordered_at = models.DateTimeField(auto_now_add=True)
    qr_code = models.CharField(max_length=255, null=True, blank=True, unique=True)

    class Meta:
        db_table = 'orders'
        constraints = [
            models.CheckConstraint(
                condition=(
                    Q(buyer_company__isnull=False) & Q(buyer_individual__isnull=True)
                ) | (
                    Q(buyer_company__isnull=True) & Q(buyer_individual__isnull=False)
                ),
                name='ck_orders_one_buyer',
            ),
            models.CheckConstraint(
                condition=Q(order_status__in=['WAITING', 'PICKING_UP', 'COMPLETED']),
                name='ck_orders_status',
            ),
            models.CheckConstraint(condition=Q(quantity__gt=0), name='ck_orders_quantity'),
            models.CheckConstraint(condition=Q(order_price__gte=0), name='ck_orders_price'),
        ]


class Payment(models.Model):
    payment_id = models.AutoField(primary_key=True)
    order = models.OneToOneField(Order, on_delete=models.PROTECT, related_name='payment')
    payment_amount = models.IntegerField()
    payment_method = models.CharField(max_length=20)

    class Meta:
        db_table = 'payment'
        constraints = [
            models.CheckConstraint(
                condition=Q(payment_amount__gte=0), name='ck_payment_amount'
            ),
        ]


class Review(models.Model):
    review_id = models.AutoField(primary_key=True)
    order = models.OneToOneField(Order, on_delete=models.PROTECT, related_name='review')
    rating = models.PositiveSmallIntegerField()
    content = models.CharField(max_length=500, null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'review'
        constraints = [
            models.CheckConstraint(
                condition=Q(rating__gte=1) & Q(rating__lte=5), name='ck_review_rating'
            ),
        ]