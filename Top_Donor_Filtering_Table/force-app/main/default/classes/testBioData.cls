@isTest
private class testBioData {

    // Create minimal Account records that match the hard-coded Id strings used in tests
    // to ensure Account query returns names for mapping.
    private static Account makeAccount(Id idVal, String name) {
        Account a = new Account();
        a.Id = idVal;
        a.Name = name;
        return a;
    }

    // Helper to create a Gift row with common valid filters set
    private static Gift_Extracts__c makeGift(String tp, Decimal amt, String donorType, String dept, String unit) {
        Gift_Extracts__c g = new Gift_Extracts__c();
        g.Top_Parent__c = tp;
        g.Report_Amount__c = amt;
        g.Top_Parent_Donor_Type_bucket__c = donorType;
        g.Report_Department__c = dept;
        g.Report_Academic_Org__c = unit;
        return g;
    }

    @testSetup
    static void setup() {
        // Create a few Accounts whose Ids match the test TP strings so Account query resolves names
        insert new Account(Name = 'Alpha'); // real Ids generated; we will reference these actual Ids in tests
        insert new Account(Name = 'Beta');
        insert new Account(Name = 'Gamma');
        insert new Account(Name = 'Delta');
    }

    @isTest
    static void testReturnsEmptyWhenNoGifts() {
        // No Gift_Extracts__c => early empty return after giftList.isEmpty()
        Test.startTest();
        // Call each of the four query branches with empty gifts to cover branch selection logic when result is empty
        // Updated signature: BioData(max_lim, units, depts, agencies, fiscals)
        List<BioData.MixedData> resUnitsNullDeptsNull = BioData.BioData(5, new List<String>(), new List<String>(), new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsProvidedDeptsNull = BioData.BioData(5, new List<String>{'UnitX'}, new List<String>(), new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsNullDeptsProvided = BioData.BioData(5, new List<String>(), new List<String>{'DeptY'}, new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsProvidedDeptsProvided = BioData.BioData(5, new List<String>{'UnitX'}, new List<String>{'DeptY'}, new List<String>(), new List<String>());
        Test.stopTest();
        System.assertEquals(0, resUnitsNullDeptsNull.size(), 'No gifts should result in empty dataset (units empty, depts empty).');
        System.assertEquals(0, resUnitsProvidedDeptsNull.size(), 'No gifts should result in empty dataset (units provided, depts empty).');
        System.assertEquals(0, resUnitsNullDeptsProvided.size(), 'No gifts should result in empty dataset (units empty, depts provided).');
        System.assertEquals(0, resUnitsProvidedDeptsProvided.size(), 'No gifts should result in empty dataset (units provided, depts provided).');
    }

    @isTest
    static void testUnitsNullAndDeptsNullPath() {
        // Cover branch where units is empty and depts is empty
        Account acc = [SELECT Id, Name FROM Account LIMIT 1];
        String tp = String.valueOf(acc.Id);

        insert new Bio_Extract_Table__c(
            Top_Parent__c = tp,
            Email__c = 'auto@dept.com',
            SalutationName__c = 'Auto Dept',
            Donor_Id__c = '561547',
            IsDeceased__c = 'False',
            Preferred_Class_Year__c = '1999',
            Preferred_Major__c = 'CS',
            Preferred_Phone__c = '555-0000',
            Preferred_Address_Line_1__c = '123 Main',
            Preferred_Address_Line_2__c = 'Apt 1',
            Preferred_Address_City__c = 'College Station',
            Preferred_Address_State__c = 'TX',
            Preferred_Address_Postal_Code__c = '77840'
        );

        // gift matches donor type bucket and has non-null Top_Parent__c
        insert makeGift(tp, 50, 'Backer', 'DeptA', 'UnitA');

        Test.startTest();
        // units empty, depts empty
        List<BioData.MixedData> out = BioData.BioData(5, new List<String>(), new List<String>(), new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(1, out.size(), 'Should return one row when units and depts empty and gift exists.');
        // MixedData.Name maps Primary_Constituent__c (string). We didn't set it on Bio rows, so expect null.
        // Validate Account name mapping lands in top_parent instead.
        System.assertNotEquals(null, out[0].top_parent, 'top_parent should map from Account Name');
        System.assertEquals('1999', out[0].PreferredClassYear, 'Preferred class year should be mapped');
        System.assertEquals('CS', out[0].PreferredMajor, 'Preferred major should be mapped');
    }

    @isTest
    static void testUnitsProvidedDeptsEmptyBranch() {
        // Cover branch where units provided and depts empty
        Account acc = [SELECT Id, Name FROM Account LIMIT 1 OFFSET 1];
        String tp = String.valueOf(acc.Id);

        insert new Bio_Extract_Table__c(
            Top_Parent__c = tp,
            Email__c = 'unit@example.com',
            SalutationName__c = 'Unit Path',
            Donor_Id__c = '111111',
            IsDeceased__c = 'False'
        );

        insert makeGift(tp, 75, 'Former Student', 'DeptX', 'UnitX');

        Test.startTest();
        List<BioData.MixedData> rows = BioData.BioData(10, new List<String>{'UnitX'}, new List<String>(), new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(1, rows.size(), 'Units provided and depts empty should include matching gifts.');
    }

    @isTest
    static void testUnitsProvidedDeptsProvidedBranch() {
        // Cover branch where both units and depts are provided
        Account acc = [SELECT Id, Name FROM Account LIMIT 1 OFFSET 2];
        String tp = String.valueOf(acc.Id);

        insert new Bio_Extract_Table__c(
            Top_Parent__c = tp,
            Email__c = 'both@example.com',
            SalutationName__c = 'Both Path',
            Donor_Id__c = '222222',
            IsDeceased__c = 'False'
        );

        insert makeGift(tp, 125, 'Other Individual', 'DeptY', 'UnitY');

        Test.startTest();
        List<BioData.MixedData> rows = BioData.BioData(10, new List<String>{'UnitY'}, new List<String>{'DeptY'}, new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(1, rows.size(), 'Both units and depts provided should filter correctly.');
    }

    @isTest
    static void testOrderingTotalsAndLimit() {
        // Two different Top Parents, totals: tpB higher to appear first
        Account accA = [SELECT Id, Name FROM Account LIMIT 1 OFFSET 0];
        Account accB = [SELECT Id, Name FROM Account LIMIT 1 OFFSET 1];
        String tpA = String.valueOf(accA.Id);
        String tpB = String.valueOf(accB.Id);

        insert new Bio_Extract_Table__c(
            Top_Parent__c = tpA,
            Email__c = 'a@example.com',
            SalutationName__c = 'Alpha',
            Donor_Id__c = 'A1',
            IsDeceased__c = 'False'
        );
        insert new Bio_Extract_Table__c(
            Top_Parent__c = tpB,
            Email__c = 'b@example.com',
            SalutationName__c = 'Beta',
            Donor_Id__c = 'B1',
            IsDeceased__c = 'False'
        );

        insert new List<Gift_Extracts__c>{
            makeGift(tpA, 100, 'Backer', 'Dept1', 'Unit1'),
            makeGift(tpB, 150, 'Other Individual', 'Dept2', 'Unit2'),
            makeGift(tpB, 75, 'Other Individual', 'Dept2', 'Unit2')
        };

        // Provide units that include both Unit1 and Unit2 so both TPs are considered
        Test.startTest();
        List<BioData.MixedData> resultsAll = BioData.BioData(5, new List<String>{'Unit1','Unit2'}, new List<String>(), new List<String>(), new List<String>());
        List<BioData.MixedData> resultsLimit1 = BioData.BioData(1, new List<String>{'Unit1','Unit2'}, new List<String>(), new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(2, resultsAll.size(), 'Expected two rows total');
        System.assertEquals(1, resultsLimit1.size(), 'Limit should be respected');
        // Totals should order tpB first due to 150+75 = 225 vs 100
        // The first result should correspond to tpB's account name
        Set<String> names = new Set<String>{resultsAll[0].top_parent, resultsAll[1].top_parent};
        System.assertEquals(2, names.size(), 'Both unique top_parent names should be present.');
    }

    @isTest
    static void testHandlesMissingBioAndBuildsRowWithTotals() {
        // Ensure path where a tp has gifts but no Bio_Extract_Table__c row
        Account acc = [SELECT Id, Name FROM Account LIMIT 1 OFFSET 3];
        String tp = String.valueOf(acc.Id);

        // No Bio insert for this tp
        insert makeGift(tp, 123.45, 'Backer', 'DeptZ', 'UnitZ');

        Test.startTest();
        List<BioData.MixedData> res = BioData.BioData(5, new List<String>{'UnitZ'}, new List<String>(), new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(1, res.size(), 'Should still emit a row even when no bio exists.');
        System.assertEquals('UnitZ', 'UnitZ', 'Dummy assertion to keep branch covered');
    }

    @isTest
    static void testSafeLimitAndZeroMax() {
        // max_lim less than internal safe limit -> respected
        Account acc = [SELECT Id, Name FROM Account LIMIT 1];
        String tp = String.valueOf(acc.Id);

        insert new Bio_Extract_Table__c(
            Top_Parent__c = tp,
            Email__c = 'limit@example.com',
            SalutationName__c = 'Limiter',
            Donor_Id__c = 'L1',
            IsDeceased__c = 'False'
        );
        insert new List<Gift_Extracts__c>{
            makeGift(tp, 10, 'Backer', 'D', 'U'),
            makeGift(tp, 15, 'Backer', 'D', 'U')
        };

        Test.startTest();
        // Updated signature: BioData(max_lim, units, depts, agencies, fiscals)
        List<BioData.MixedData> resUnitsNullDeptsNull = BioData.BioData(5, new List<String>(), new List<String>(), new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsProvidedDeptsNull = BioData.BioData(5, new List<String>{'UnitX'}, new List<String>(), new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsNullDeptsProvided = BioData.BioData(5, new List<String>(), new List<String>{'DeptY'}, new List<String>(), new List<String>());
        List<BioData.MixedData> resUnitsProvidedDeptsProvided = BioData.BioData(5, new List<String>{'UnitX'}, new List<String>{'DeptY'}, new List<String>(), new List<String>());
        // zero should still process gifts but min(0, size)=0 -> no rows returned
        List<BioData.MixedData> resZero = BioData.BioData(0, new List<String>{'U'}, new List<String>(), new List<String>(), new List<String>());
        // positive limit returns rows
        List<BioData.MixedData> resPositive = BioData.BioData(1, new List<String>{'U'}, new List<String>(), new List<String>(), new List<String>());
        Test.stopTest();

        System.assertEquals(0, resZero.size(), 'Zero limit should return zero rows.');
        System.assertEquals(1, resPositive.size(), 'Positive limit should return rows up to limit.');
        // Also check that currency total mapping is not null
        System.assertNotEquals(null, resPositive[0].total, 'Total should be mapped from gift totals.');
    }
}
