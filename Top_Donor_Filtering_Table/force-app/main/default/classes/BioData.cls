public with sharing class BioData {
    
    public class MixedData{
        //declare the field names for the table and define their type
        @AuraEnabled public String top_parent;
        @AuraEnabled public String email;
        @AuraEnabled public String donorId;
        @AuraEnabled public String Name;
        @AuraEnabled public String isDeceased;
        @AuraEnabled public String salutation;
        @AuraEnabled public Decimal total;
        @AuraEnabled public String SpouseName;
        @AuraEnabled public String PreferredClassYear;
        @AuraEnabled public String PreferredMajor;
        @AuraEnabled public String PreferredAddressLine1;
        @AuraEnabled public String PreferredAddressLine2;
        @AuraEnabled public String PreferredAddressCity;
        @AuraEnabled public String PreferredAddressState;
        @AuraEnabled public String PreferredAddressPostalCode;
        //@AuraEnabled public String PreferredPhone;

        //Create a data set named MixedData containing the variables defines above
        //, String  PreferredAddressLine1, String PreferredAddressLine2, String PreferredAddressCity, String PreferredAddressState, String PreferredAddressPostalCode, String PreferredPhone
        public MixedData(String top_parent, String donorId, String email, String Name, String salutation,  String isDeceased, String SpouseName, String PreferredClassYear, String PreferredMajor, Decimal total,  String PreferredAddressLine1, String PreferredAddressLine2, String PreferredAddressCity, String PreferredAddressState, String PreferredAddressPostalCode){
            //Assign attributes (fields) to this data set
            this.top_parent = top_parent;
            this.email = email;
            this.donorId = donorId;
            this.Name = Name;
            this.isDeceased = isDeceased;
            this.total = total;
            // Format currency consistently with two decimals, including for 0 or null
            this.SpouseName = SpouseName;
            this.PreferredClassYear = PreferredClassYear;
            this.PreferredMajor = PreferredMajor;
           this.PreferredAddressLine1 = PreferredAddressLine1;
           this.PreferredAddressLine2 = PreferredAddressLine2;
            this.PreferredAddressCity = PreferredAddressCity;
           this.PreferredAddressState = PreferredAddressState;
            this.PreferredAddressPostalCode = PreferredAddressPostalCode;
           // this.PreferredPhone = PreferredPhone;
            this.salutation = salutation;
        }

    }
    //list<String> dept, List<String> agency, List<String> fiscal, Boolean dead, Boolean planned 
    @AuraEnabled(cacheable = true)
    public static List<MixedData> BioData(Integer max_lim, list<String> units, List<String> depts, List<String> agencies, List<String> fiscals) {
        System.debug('ENTERING BioData');
        List<MixedData> dataList = new List<MixedData>();

        List<Gift_Extracts__c> giftList = new List<Gift_Extracts__c>();
        System.debug('BioData.start max_lim=' + max_lim + ' units=' + units + ' depts=' + depts);

        // Guard max limit
        Integer safeLimit = 3000;
        if (max_lim != null && max_lim < safeLimit) {
            safeLimit = max_lim;
        }

        //If Fiscal Year List is empty add null, and 1900 to 2060
        if (fiscals == null || fiscals.isEmpty()) {
            fiscals = new List<String>();
            fiscals.add(null);
            for (Integer i = 1900; i <= 2060; i++) {
                fiscals.add(String.valueOf(i));
            }
        }
        
        //If agency bucket is empty, add all
        if (agencies == null || agencies.isEmpty()) {
            agencies = new List<String>();
            agencies.add(null);
            agencies.add('12th Man');
            agencies.add('AFS');
            agencies.add('Bush Foundation');
            agencies.add('TAMF');
        }
        
        // Query gifts filtered by units if provided
        if (units == null || units.isEmpty()) {
            
            if(depts == null || depts.isEmpty()) {//0,0
                // Get all departments to populate depts if none provided
                giftList = [
                    SELECT Report_Amount__c, Top_Parent__c, Report_Department__c, Report_Academic_Org__c, Top_Parent_Donor_Type_bucket__c, Fiscal_year__c
                    FROM Gift_Extracts__c
                    WHERE Top_Parent_Donor_Type_bucket__c IN ('Backer', 'Former Student', 'Other Individual')
                    AND Top_Parent__c != NULL
                    AND Fiscal_year__c IN :fiscals
                    //AND Agency_bucket__c  IN :agencies
                    LIMIT 3000];
            }else{
                //0,1
                giftList = [
                    SELECT Report_Amount__c, Top_Parent__c, Report_Department__c, Report_Academic_Org__c, Top_Parent_Donor_Type_bucket__c, Fiscal_year__c
                    FROM Gift_Extracts__c
                    WHERE Top_Parent_Donor_Type_bucket__c IN ('Backer', 'Former Student', 'Other Individual')
                    AND Top_Parent__c != NULL
                    AND Report_Department__c IN :depts
                    AND Fiscal_year__c IN :fiscals
                    //AND Agency_bucket__c  IN :agencies
                    LIMIT 3000];
            }
            
            System.debug('Gift query (units empty) rows=' + giftList.size());
        } else {
           if(depts == null || depts.isEmpty()) {//1,0
                // Get all departments to populate depts if none provided
                giftList = [
                    SELECT Report_Amount__c, Top_Parent__c, Report_Department__c, Report_Academic_Org__c, Top_Parent_Donor_Type_bucket__c, Fiscal_year__c
                    FROM Gift_Extracts__c
                    WHERE Top_Parent_Donor_Type_bucket__c IN ('Backer', 'Former Student', 'Other Individual')
                    AND Top_Parent__c != NULL
                    AND Report_Academic_Org__c IN :units
                    AND Fiscal_year__c IN :fiscals
                    //AND Agency_bucket__c  IN :agencies
                    LIMIT 3000];
            }else{
                //1,1
                giftList = [
                    SELECT Report_Amount__c, Top_Parent__c, Report_Department__c, Report_Academic_Org__c, Top_Parent_Donor_Type_bucket__c, Fiscal_year__c
                    FROM Gift_Extracts__c
                    WHERE Top_Parent_Donor_Type_bucket__c IN ('Backer', 'Former Student', 'Other Individual')
                    AND Top_Parent__c != NULL
                    AND Report_Academic_Org__c IN :units
                    AND Report_Department__c IN :depts
                    AND Fiscal_year__c IN :fiscals
                    //AND Agency_bucket__c  IN :agencies
                    LIMIT 3000];
            }
            System.debug('Gift query (units provided) rows=' + giftList.size());
        }

        if (giftList.isEmpty()) {
            System.debug('No gift rows matched filters. Returning empty data.');
            return dataList;
        }

        // Unique Top Parents and totals
        List<String> topParentIds = new List<String>();
        Map<String, Decimal> reporttotals = new Map<String, Decimal>();

        for (Gift_Extracts__c g : giftList) {
            // Log a few sample records to help diagnose filter mismatches
            String tp = g.Top_Parent__c;
            if (!topParentIds.contains(tp)) {
                topParentIds.add(tp);
            }
            if (reporttotals.containsKey(tp)) {
                reporttotals.put(tp, reporttotals.get(tp) + g.Report_Amount__c);
            } else {
                reporttotals.put(tp, g.Report_Amount__c);
            }
        }
        System.debug('report totals size = ' + reporttotals.size());
        if (topParentIds.isEmpty()) {
            System.debug('No distinct Top_Parent__c found from gifts. Returning empty.');
            return dataList;
        }

        // Order Top Parents by total desc (simple selection style like original, but safe)
        List<String> orderedtopparents = new List<String>();
        Integer size = topParentIds.size();

        for (Integer i = 0; i < size; i++) {
            Decimal nextamount = 0;
            String nextId;
            for (Integer j = 0; j < size; j++) {
                String curId = topParentIds[j];
                if (orderedtopparents.contains(curId)){
                    continue;
                }
                Decimal curamount = reporttotals.get(curId);
                if (curamount > nextamount) {
                    nextId = curId;
                    nextamount = curamount;
                }
            }
            if (nextId != null) {
                orderedtopparents.add(nextId);
            }
        }

        system.debug('orderedtopparents size = ' + orderedtopparents.size());
        // Limit the list safely
        Integer outCount = Math.min(safeLimit, orderedtopparents.size());
        List<String> limitedtopparents = new List<String>();
        for (Integer k = 0; k < outCount; k++) {
            limitedtopparents.add(orderedtopparents[k]);
        }
        System.debug('limitedtopparents size=' + limitedtopparents.size() + ' outCount=' + outCount + ' ids=' + limitedtopparents);

        // Primary_Constituent__c is the Salesforce Id of the top parent on Bio_Extract__c.
        // Build Id sets from 15- or 18-char strings; rely on Id.valueOf validation.
    

        // Query all bios for these Top Parents; prefer rows where Primary_Constituent__c == Top_Parent__c
        List<Bio_Extract_Table__c> bioRows = [
            // Include all fields later read to avoid SObjectException (Preferred_Phone__c was missing)
            SELECT Top_Parent__c, Email__c, SalutationName__c, Donor_Id__c, IsDeceased__c, Primary_Constituent__c, Spouse_Name__c, Preferred_Class_Year__c, Preferred_Major__c, Preferred_Phone__c, Preferred_Address_Line_1__c, Preferred_Address_Line_2__c, Preferred_Address_Postal_Code__c, Preferred_Address_City__c, Preferred_Address_State__c
            FROM Bio_Extract_Table__c
            WHERE Top_Parent__c IN : limitedtopparents
        ];

        System.debug('Bio rows fetched for limited parents: ' + bioRows.size());
        Map<String, Bio_Extract_Table__c> bioByTopParent = new Map<String, Bio_Extract_Table__c>();
        for (Bio_Extract_Table__c b : bioRows) {
            if (b.Top_Parent__c == null) {
                continue;
            }
            // If there isn't an entry yet, set the first encountered row as fallback
            if (!bioByTopParent.containsKey(b.Top_Parent__c)) {
                bioByTopParent.put(b.Top_Parent__c, b);
            }
            // If this row is the "primary" (Primary_Constituent__c equals Top_Parent__c), override to prefer it
            
        }

        
        
        List<Account> accounts = [
            SELECT Id, Name
            FROM Account
            WHERE Id IN : limitedtopparents
        ];
        Map<String, String> accountNames = new Map<String, String>();
        for (Account a : accounts) {
            accountNames.put(String.valueOf(a.Id), a.Name);
        }

        // Build output maintaining order defined by orderedtopparents/limitedtopparents
        for (String tpId : limitedtopparents) {
            Bio_Extract_Table__c bio = bioByTopParent.get(tpId);
            // If no bio record, still emit a row with name and total; guard all dereferences
            String topparentName = accountNames.get(tpId);
            Decimal totalAmount = reporttotals.get(tpId);
            String curPrimaryCon = bio == null ? null : String.valueOf(bio.Primary_Constituent__c);
            String curEmail = bio == null ? null : String.valueOf(bio.Email__c);
            String curDonor = bio == null ? null : String.valueOf(bio.Donor_Id__c);
            String curSal = bio == null ? null : String.valueOf(bio.SalutationName__c);
            String curDead = bio == null ? null : String.valueOf(bio.IsDeceased__c);
            String curSpouse = bio == null ? null : String.valueOf(bio.Spouse_Name__c);
            String curPrefClassYear = bio == null ? null : String.valueOf(bio.Preferred_Class_Year__c);
            String curPrefPhone = bio == null ? null : String.valueOf(bio.Preferred_Phone__c);
            String curPrefMajor = bio == null ? null : String.valueOf(bio.Preferred_Major__c);
            String curPrefAddr1 = bio == null ? null : String.valueOf(bio.Preferred_Address_Line_1__c);
            String curPrefAddr2 = bio == null ? null : String.valueOf(bio.Preferred_Address_Line_2__c);
            String curPrefAddrCity = bio == null ? null : String.valueOf(bio.Preferred_Address_City__c);
            String curPrefAddrState  = bio == null ? null : String.valueOf(bio.Preferred_Address_State__c);
            String curPrefAddrZip = bio == null ? null : String.valueOf(bio.Preferred_Address_Postal_Code__c);

            dataList.add(new MixedData(topparentName, curDonor, curEmail, curPrimaryCon, curSal, curDead, curSpouse, curPrefClassYear, curPrefMajor, totalAmount, curPrefAddr1, curPrefAddr2, curPrefAddrCity, curPrefAddrState, curPrefAddrZip));
        }

        return dataList;
    }
}
