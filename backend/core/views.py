from django.db import connection
from django.http import JsonResponse


def health(request):
    return JsonResponse({'status': 'ok'})


def health_db(request):
    try:
        with connection.cursor() as cursor:
            cursor.execute('SHOW TABLES')
            tables = [row[0] for row in cursor.fetchall()]
        return JsonResponse({'status': 'ok', 'tables': tables})
    except Exception as e:
        return JsonResponse({'status': 'error', 'message': str(e)}, status=500)