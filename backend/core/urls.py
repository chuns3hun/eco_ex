from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from . import order_views, views

urlpatterns = [
    path('health/', views.health),
    path('health/db/', views.health_db),

    path('auth/company/signup/', views.company_signup),
    path('auth/individual/signup/', views.individual_signup),
    path('auth/login/', views.login),
    path('auth/token/refresh/', TokenRefreshView.as_view()),
    path('auth/me/', views.me),

    path('materials/', views.MaterialListCreateView.as_view()),
    path('materials/<int:material_id>/', views.MaterialDetailView.as_view()),
    path(
        'materials/<int:material_id>/pickup-slots/',
        views.PickupSlotListCreateView.as_view(),
    ),

    # 새 API (order_views.py)
    path('orders/', order_views.orders),                                  # #11, #12
    path('orders/scan/', order_views.order_scan),                         # #14
    path('orders/<int:order_id>/', order_views.order_detail),             # #13
    path('orders/<int:order_id>/complete/', order_views.order_complete),  # #15
    path('orders/<int:order_id>/review/', order_views.order_review),      # #16
    path('sellers/<int:company_id>/', order_views.seller_detail),         # #18
    path('sellers/<int:company_id>/reviews/', order_views.seller_reviews),  # #19
]