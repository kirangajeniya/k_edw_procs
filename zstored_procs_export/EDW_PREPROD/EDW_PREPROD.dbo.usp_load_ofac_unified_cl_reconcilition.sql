-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ofac_unified_cl_reconcilition


CREATE Procedure usp_load_ofac_unified_cl_reconcilition

AS

BEGIN
        with CL_Global_cte1 as 
        (
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Default'
        EXCEPT
        Select distinct companycode from ofac_entity_master where isactive=1 and iscurrent=1),

        CL_Global_cte2 as 
        (
        Select distinct companycode from ofac_entity_master where isactive=1 and iscurrent=1
        EXCEPT
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Default'
        ),

        CL_Singapore_cte1 as 
        (
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Singapore Stand-Alone' 
        EXCEPT
        Select distinct companycode from ofac_entity_master  where feedname='Singapore_feed' and isactive=1 and iscurrent=1),

        CL_Singapore_cte2 as 
        (
        Select distinct companycode from ofac_entity_master where feedname='Singapore_feed' and isactive=1 and iscurrent=1
        EXCEPT
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Singapore Stand-Alone' 
        ),

        CL_Lloyds_cte1 as 
        (
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Lloyds Brussels Stand-Alone'  
        EXCEPT
        Select distinct companycode from ofac_entity_master where feedname='Lloyds_feed' and isactive=1 and iscurrent=1),

        CL_Lloyds_cte2 as 
        (
        Select distinct companycode from ofac_entity_master where feedname='Lloyds_feed' and isactive=1 and iscurrent=1
        EXCEPT
        Select distinct companycode from Compliance_link_data where isactive='A' and Datasetname='Lloyds Brussels Stand-Alone'
        )

        Select '**********************************************************************************************************' as feedname
        UNION ALL
        Select 'REC2: Active in UAT Compliance Link vs Active in Unified table' as feedname
        UNION ALL
        Select convert(varchar(25), getUTCDate(), 120) as feedname
        UNION ALL
        Select '**********************************************************************************************************' as feedname
        UNION ALL
        Select '**************** Global Feed - Unified table Active Record Count:' as feedname
        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from ofac_entity_master  (nolock) where isactive=1 and iscurrent=1

        UNION ALL

        Select '**************** Global Feed - CL Active Case Search Report Record Count:' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from Compliance_link_data where isactive='A' and Datasetname='Default'

        UNION ALL

        Select '**************** Global Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Global_cte1

        UNION ALL

        Select '**************** Global Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname
        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Global_cte2

        UNION ALL
        Select '**************** Singapore Feed - Unified table Active Record Count:' as feedname
        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from ofac_entity_master  (nolock) where isactive=1 and iscurrent=1 and feedname='Singapore_feed'

        UNION ALL

        Select '**************** Singapore Feed - CL Active Case Search Report Record Count:' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from Compliance_link_data where isactive='A' and Datasetname='Singapore Stand-Alone' 

        UNION ALL

        Select '**************** Singapore Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Singapore_cte1

        UNION ALL
        Select '**************** Singapore Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Singapore_cte2

        UNION ALL

        Select '**************** Lloyds Feed - Unified table Active Record Count:' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from ofac_entity_master  (nolock) where isactive=1 and iscurrent=1 and feedname='Lloyds_feed'

        UNION ALL

        Select '**************** Lloyds Feed - CL Active Case Search Report Record Count:' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) as RecordCount 
        from Compliance_link_data where isactive='A' and Datasetname='Lloyds Brussels Stand-Alone'  

        UNION ALL

        Select '**************** Lloyds Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Lloyds_cte1

        UNION ALL

        Select '**************** Lloyds Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname

        UNION ALL

        Select cast(count(distinct companycode) as varchar(10)) from CL_Lloyds_cte2 

        UNION ALL

        Select '**************** Global Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select * from CL_Global_cte1

        UNION ALL

        Select '**************** Global Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname

        UNION ALL

        Select * from CL_Global_cte2

        UNION ALL

        Select '**************** Singapore Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select * from CL_Singapore_cte1
        UNION ALL

        Select '**************** Singapore Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname

        UNION ALL

        Select * from CL_Singapore_cte2
        UNION ALL

        Select '**************** Lloyds Feed - 1-Unmatched CompanyCode count (Present in CL Report but Missing/Deactivated in Unified table):' as feedname

        UNION ALL

        Select * from CL_Lloyds_cte1

        UNION ALL

        Select '**************** Lloyds Feed - 1-Unmatched CompanyCode count (Present in Unified table but Missing/Deactivated in CL Report):' as feedname

        UNION ALL

        Select * from CL_Lloyds_cte2
    END;