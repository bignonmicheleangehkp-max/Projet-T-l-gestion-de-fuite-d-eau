import requests
from django.http import JsonResponse

def envoyer_mon_sms(request):
    # 1. Vos identifiants (à récupérer sur votre tableau de bord textbee.dev)
    API_KEY = "COLLEZ_VOTRE_CLE_API_ICI"
    DEVICE_ID = "COLLEZ_L_ID_DE_VOTRE_TELEPHONE_ICI"
    
    # 2. L'adresse officielle de TextBee pour votre téléphone
    url = f"https://textbee.dev{DEVICE_ID}/send-sms"
    
    # 3. Le message et le numéro (au format +229 + 10 chiffres)
    donnees = {
        "recipients": ["+2290197000000"], 
        "message": "Bonjour ! Ceci est un test depuis mon serveur Django."
    }
    
    # 4. La sécurité (votre clé API)
    headers = {
        "x-api-key": API_KEY
    }
    
    # 5. Envoi de l'ordre au téléphone
    reponse = requests.post(url, json=donnees, headers=headers)
    
    # On renvoie le résultat dans le navigateur pour vérifier
    return JsonResponse(reponse.json(), status=reponse.status_code)
