from django.conf import settings
from django.contrib import admin
from django.urls import include, path, re_path
from django.views.static import serve

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/v1/', include('core.urls')),
    # 업로드 사진(/media/...)은 DEBUG와 상관없이 Django가 파일을 직접 보내 준다.
    # (nginx 없이 gunicorn만 쓰는 발표용 서버라 이 방법이 가장 간단하다)
    re_path(r'^media/(?P<path>.*)$', serve, {'document_root': settings.MEDIA_ROOT}),
]
