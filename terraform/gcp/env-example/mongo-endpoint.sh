#!/bin/bash
gcloud config set project notex-445302

for i in {0..49}
do
  gcloud compute addresses create notex-mongo-ip-"$i" \
    --region=us-central1 \
    --subnet=prod-notex-private-subnet
done

for i in {0..49}
do
  if [ "$(gcloud compute addresses describe notex-mongo-ip-"$i" --region=us-central1 --format="value(status)")" != "RESERVED" ]; then
    echo "notex-mongo-ip-$i is not RESERVED";
    exit 1;
  fi
done

for i in {0..49}
do
  gcloud compute forwarding-rules create notex-mongo-"$i" \
    --region=us-central1 \
    --network=prod-notex-vpc	 \
    --address=notex-mongo-ip-"$i" \
    --allow-psc-global-access \
    --target-service-attachment=projects/p-mlnphhswzhoo7pkqocduo3r6/regions/us-central1/serviceAttachments/sa-us-central1-677f73b94aa106282905cc26-"$i"
done

if [ "$(gcloud compute forwarding-rules list --regions=us-central1 --format="csv[no-heading](name)" --filter="(name:notex-mongo*)" | wc -l)" -gt 50 ]; then
  echo "Project has too many forwarding rules that match prefix notex-mongo. Either delete the competing resources or choose another endpoint prefix."
  exit 2;
fi

gcloud compute forwarding-rules list --regions=us-central1 --format="json(IPAddress,name)" --filter="name:(notex-mongo*)" > atlasEndpoints-notex-mongo.json
