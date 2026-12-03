
 /**************************************************************************************************
  **        Name:  dbo.V_EDW_PRODUCER_delta
  **        Desc:	
  **
  **        Date:       Author:            Description:
  **        ----------	-----------------  ---------------------------------------
  **        ?           ?                  Initial version.
  **      09-Aug-2017 Tom Pickrell         Update view to include data from the V_EDW_PRODUCER_FULL_WITH_CDC_C5 table
  **      09-Jun-2022 Sonal Pathak         Update view to include PRODFEIN column
  **************************************************************************************************/
  
CREATE VIEW dbo.V_EDW_PRODUCER_delta
AS
SELECT [PRODID]
      ,[PRODNAME]
      ,[PRODGROUP]
      ,[PRODADDRESS1]
      ,[PRODADDRESS2]
      ,[PRODCITY]
      ,[PRODSTATE]
      ,[PRODZIP]
      ,[PRODZIP4]
      ,[PRODPHONE]
      ,[PRODFAX]
      ,[PRODEMAIL]
      ,[PRODTYPE]
      ,[PROD_DIST_DESIGNATION]
      ,[AGENCY_SL_LICENSE]
      ,[PARTNER_TYPE]
      ,[PRODINTERNALNAME]
      ,[PRODZONE]
      ,[LASTUPDATEDATE]
      ,[COUNTRY]
      ,[MANAGER]
      ,[PRODFEIN]
  FROM [AW_SRC].[darwin].[V_EDW_PRODUCER]
  UNION ALL
SELECT [PRODID]
      ,[PRODNAME]
      ,[PRODGROUP]
      ,[PRODADDRESS1]
      ,[PRODADDRESS2]
      ,[PRODCITY]
      ,[PRODSTATE]
      ,[PRODZIP]
      ,[PRODZIP4]
      ,[PRODPHONE]
      ,[PRODFAX]
      ,[PRODEMAIL]
      ,[PRODTYPE]
      ,[PROD_DIST_DESIGNATION]
      ,[AGENCY_SL_LICENSE]
      ,[PARTNER_TYPE]
      ,[PRODINTERNALNAME]
      ,[PRODZONE]
      ,[LASTUPDATEDATE]
      ,[COUNTRY]
      ,[MANAGER]
	  ,NULL AS [PRODFEIN]
  FROM [SRC_DRW_DB].[dbo].[V_EDW_PRODUCER_FULL_WITH_CDC_C5]
  where [LASTUPDATEDATE] >= DATEADD(day,DATEDIFF(day,0,GETDATE())-4,0)

