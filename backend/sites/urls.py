from django.urls import path

from .views import LoginView, SiteDetail, SiteList, me

urlpatterns = [
    path("auth/login/", LoginView.as_view()),
    path("me/", me),
    path("sites/", SiteList.as_view()),
    path("sites/<int:pk>/", SiteDetail.as_view()),
]
