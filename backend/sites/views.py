from rest_framework import generics
from rest_framework.authtoken.models import Token
from rest_framework.authtoken.views import ObtainAuthToken
from rest_framework.decorators import api_view
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

from .models import Site
from .serializers import SiteSerializer


def _user_payload(user):
    return {
        "id": user.id,
        "username": user.username,
        "email": user.email,
        "is_staff": user.is_staff,
    }


class LoginView(ObtainAuthToken):
    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request, *args, **kwargs):
        serializer = self.serializer_class(data=request.data, context={"request": request})
        serializer.is_valid(raise_exception=True)
        user = serializer.validated_data["user"]
        token, _ = Token.objects.get_or_create(user=user)
        return Response({"token": token.key, "user": _user_payload(user)})


@api_view(["GET"])
def me(request):
    return Response(_user_payload(request.user))


class SiteList(generics.ListAPIView):
    queryset = Site.objects.all().order_by("nom")
    serializer_class = SiteSerializer
    pagination_class = None


class SiteDetail(generics.RetrieveAPIView):
    queryset = Site.objects.all()
    serializer_class = SiteSerializer
