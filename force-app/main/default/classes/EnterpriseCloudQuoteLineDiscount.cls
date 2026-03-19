/**
 * Aplica en el Quote el descuento por volumen definido en Volume_Discount_Tier__mdt
 * sobre todas las líneas cuyo producto sea familia "Enterprise Cloud".
 *
 * Número de usuarios = cantidad de la línea del bundle (EC-BUNDLE-001); si no hay,
 * el máximo de cantidad entre líneas Enterprise Cloud del mismo quote.
 *
 * El descuento se escribe en QuoteLineItem.Discount (%), que el total del quote respeta.
 */
public with sharing class EnterpriseCloudQuoteLineDiscount {

    private static Boolean running = false;

    public static void applyFromTrigger(
        List<QuoteLineItem> newList,
        Map<Id, QuoteLineItem> oldMap
    ) {
        if (running || newList == null || newList.isEmpty()) {
            return;
        }

        Set<Id> quoteIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();
        for (QuoteLineItem qli : newList) {
            if (qli.QuoteId != null) {
                quoteIds.add(qli.QuoteId);
            }
            if (qli.Product2Id != null) {
                productIds.add(qli.Product2Id);
            }
        }
        if (quoteIds.isEmpty()) {
            return;
        }

        Map<Id, Product2> productById = productIds.isEmpty()
            ? new Map<Id, Product2>()
            : new Map<Id, Product2>([
                  SELECT Id, Family, ProductCode
                  FROM Product2
                  WHERE Id IN :productIds
              ]);

        Boolean touchesEc = false;
        for (QuoteLineItem qli : newList) {
            Product2 p = productById.get(qli.Product2Id);
            if (p != null && p.Family == 'Enterprise Cloud') {
                touchesEc = true;
                break;
            }
        }
        if (!touchesEc) {
            return;
        }

        Map<Id, List<QuoteLineItem>> linesByQuote = new Map<Id, List<QuoteLineItem>>();
        for (QuoteLineItem row : [
            SELECT Id, QuoteId, Product2Id, Quantity, Product2.Family, Product2.ProductCode
            FROM QuoteLineItem
            WHERE QuoteId IN :quoteIds
        ]) {
            if (!linesByQuote.containsKey(row.QuoteId)) {
                linesByQuote.put(row.QuoteId, new List<QuoteLineItem>());
            }
            linesByQuote.get(row.QuoteId).add(row);
        }

        for (QuoteLineItem qli : newList) {
            if (qli.QuoteId == null) {
                continue;
            }
            List<QuoteLineItem> bucket = linesByQuote.get(qli.QuoteId);
            if (bucket == null) {
                bucket = new List<QuoteLineItem>();
                linesByQuote.put(qli.QuoteId, bucket);
            }
            if (qli.Id == null) {
                bucket.add(qli);
            } else {
                Boolean replaced = false;
                for (Integer i = 0; i < bucket.size(); i++) {
                    if (bucket[i].Id == qli.Id) {
                        bucket.set(i, qli);
                        replaced = true;
                        break;
                    }
                }
                if (!replaced) {
                    bucket.add(qli);
                }
            }
        }

        Set<Id> allProdIds = new Set<Id>();
        for (List<QuoteLineItem> lst : linesByQuote.values()) {
            for (QuoteLineItem x : lst) {
                if (x.Product2Id != null) {
                    allProdIds.add(x.Product2Id);
                }
            }
        }
        allProdIds.addAll(productById.keySet());
        Map<Id, Product2> fullProd = allProdIds.isEmpty()
            ? new Map<Id, Product2>()
            : new Map<Id, Product2>([
                  SELECT Id, Family, ProductCode
                  FROM Product2
                  WHERE Id IN :allProdIds
              ]);

        Map<Id, Decimal> discountByQuote = new Map<Id, Decimal>();
        for (Id qId : linesByQuote.keySet()) {
            Integer users = resolveUserCount(linesByQuote.get(qId), fullProd);
            discountByQuote.put(
                qId,
                EnterpriseCloudPricingService.getVolumeDiscountPercent(users)
            );
        }

        running = true;
        try {
            for (QuoteLineItem qli : newList) {
                Product2 p = productById.get(qli.Product2Id);
                if (p == null || p.Family != 'Enterprise Cloud') {
                    continue;
                }
                Decimal pct = discountByQuote.get(qli.QuoteId);
                if (pct == null) {
                    pct = 0;
                }
                if (qli.Discount != pct) {
                    qli.Discount = pct;
                }
            }
        } finally {
            running = false;
        }
    }

    private static Integer resolveUserCount(
        List<QuoteLineItem> lines,
        Map<Id, Product2> prodMap
    ) {
        Decimal bundleQty = 0;
        Decimal maxEc = 0;
        for (QuoteLineItem qli : lines) {
            Product2 p = qli.Product2 != null ? qli.Product2 : prodMap.get(qli.Product2Id);
            if (p == null || p.Family != 'Enterprise Cloud') {
                continue;
            }
            Decimal q = qli.Quantity == null ? 0 : qli.Quantity;
            maxEc = Math.max(maxEc, q);
            if (p.ProductCode == 'EC-BUNDLE-001') {
                bundleQty = Math.max(bundleQty, q);
            }
        }
        Decimal effective = bundleQty > 0 ? bundleQty : maxEc;
        Integer users = effective.intValue();
        if (users < 1) {
            users = 1;
        }
        return users;
    }
}
