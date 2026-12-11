from django.contrib import admin
from .models import Contact, Notification


@admin.register(Contact)
class ContactAdmin(admin.ModelAdmin):
    list_display = ("prenom", "nom", "email", "telephone", "whatsapp")
    search_fields = ("nom", "prenom", "email", "whatsapp")


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ("created_at", "canal", "statut", "contact", "destinataire", "alert")
    list_filter = ("canal", "statut", "created_at")
    search_fields = ("destinataire", "message", "erreur", "contact__nom")
    readonly_fields = [f.name for f in Notification._meta.fields]
    date_hierarchy = "created_at"

    def has_add_permission(self, request):
        return False