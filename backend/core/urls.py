from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from . import views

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
]