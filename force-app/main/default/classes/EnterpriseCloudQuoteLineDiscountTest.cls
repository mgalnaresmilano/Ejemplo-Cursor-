@IsTest
private class EnterpriseCloudQuoteLineDiscountTest {

    @IsTest
    static void testVolumeDiscountAppliedOnQuoteLine() {
        Product2 bundle = new Product2(
            Name        = 'EC Test Bundle',
            ProductCode = 'EC-BUNDLE-001',
            Family      = 'Enterprise Cloud',
            IsActive    = true
        );
        insert bundle;

        Id pbId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = pbId,
            Product2Id   = bundle.Id,
            UnitPrice    = 50,
            IsActive     = true
        );
        insert pbe;

        String u = String.valueOf(Crypto.getRandomInteger());
        Account acc = new Account(Name = 'Acc EC ' + u);
        insert acc;
        Opportunity opp = new Opportunity(
            Name              = 'Opp EC ' + u,
            StageName         = 'Prospecting',
            CloseDate         = Date.today().addMonths(1),
            AccountId         = acc.Id,
            Pricebook2Id      = pbId
        );
        insert opp;

        Quote q = new Quote(
            Name          = 'Q EC',
            OpportunityId = opp.Id,
            Pricebook2Id  = pbId,
            Status        = 'Draft'
        );
        insert q;

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = q.Id,
            Product2Id       = bundle.Id,
            PricebookEntryId = pbe.Id,
            Quantity         = 25,
            UnitPrice        = 50
        );
        insert qli;

        qli = [SELECT Discount FROM QuoteLineItem WHERE Id = :qli.Id];
        Decimal expected = EnterpriseCloudPricingService.getVolumeDiscountPercent(25);
        System.assertEquals(
            expected,
            qli.Discount,
            'Discount debe coincidir con tramo volumen para 25 usuarios'
        );
    }

    @IsTest
    static void testNoDiscountBelow20Users() {
        Product2 bundle = new Product2(
            Name        = 'EC Test Modulo',
            ProductCode = 'EC-TEST-MOD-001',
            Family      = 'Enterprise Cloud',
            IsActive    = true
        );
        insert bundle;
        Id pbId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = pbId,
            Product2Id   = bundle.Id,
            UnitPrice    = 50,
            IsActive     = true
        );
        insert pbe;
        String u = String.valueOf(Crypto.getRandomInteger());
        Account acc = new Account(Name = 'A2 ' + u);
        insert acc;
        Opportunity opp = new Opportunity(
            Name         = 'O2 ' + u,
            StageName    = 'Prospecting',
            CloseDate    = Date.today().addMonths(1),
            AccountId    = acc.Id,
            Pricebook2Id = pbId
        );
        insert opp;
        Quote q = new Quote(
            Name          = 'Q2',
            OpportunityId = opp.Id,
            Pricebook2Id  = pbId,
            Status        = 'Draft'
        );
        insert q;
        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = q.Id,
            Product2Id       = bundle.Id,
            PricebookEntryId = pbe.Id,
            Quantity         = 5,
            UnitPrice        = 50
        );
        insert qli;
        qli = [SELECT Discount FROM QuoteLineItem WHERE Id = :qli.Id];
        System.assertEquals(0, qli.Discount);
    }
}
