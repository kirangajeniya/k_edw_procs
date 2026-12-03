-- Database: EIOPA
-- Schema: blackrock
-- Procedure: usp_load_awflat_solv2_qrt


CREATE PROCEDURE [blackrock].[usp_load_awflat_solv2_qrt]
AS
BEGIN

	DECLARE @t table( ID INT);
	DECLARE @id INT = 0;

	INSERT INTO [blackrock].[awflat_solv2_qrt_summary]
		([FILENAME] ,
		   [INSTRUMENTS_Id] ,
		   [ASOF_DATE] ,
		   [CREATE_DATE] ,
		   [RECORDS])
		OUTPUT INSERTED.ID INTO @t
	SELECT [FILENAME] ,
		   [INSTRUMENTS_Id] ,
		   [ASOF_DATE] ,
		   [CREATE_DATE] ,
		   [RECORDS] 
	FROM [AW_SRC].[blackrock].[awflat_solv2_qrt_summary]

	SELECT @id = ID
	FROM @t

	INSERT INTO EIOPA.blackrock.awflat_solv2_qrt_data
		(AW_SUMMARY_ID ,
	       Position ,
	       Cusip ,
	       Security_ID ,
	       Security_ID_Type ,
	       CIC ,
	       CIC_Asset_Category ,
	       Coupon ,
	       Maturity ,
	       Currency ,
	       Country_Inssuance ,
	       Geographical ,
	       Security_Group ,
	       Security_Type ,
	       AG_Issue ,
	       Issuer_Name ,
	       Issuer_Sector ,
	       Issuer_Country ,
	       Parent_Issuer_Name ,
	       Issuer_LEI ,
	       Ult_Issuer_LEI ,
	       Issuer_Code_Type ,
	       Ult_Issuer_Code_Type ,
	       LEH_External_Rating ,
	       Ratings_Agency ,
	       Modified_Dur ,
	       Effective_Dur ,
	       Spread_Dur ,
	       Effective_Convexity ,
	       WAL ,
	       Yield_to_maturity ,
	       OAS ,
	       Original_Face ,
	       Current_Face ,
	       Market_Price ,
	       Dirty_Price ,
	       Price_Source ,
	       Base_Clean_MV ,
	       Local_Clean_MV ,
	       Base_Ful_MV ,
	       Local_Full_MV ,
	       FX_Rate ,
	       Local_Accrued ,
	       Accrued_Interest ,
	       Total_Par ,
	       Percent_Par ,
	       Structured_Product_Type ,
	       Capital_Protection ,
	       Collateral_Current_Balance ,
	       Collateral_Type ,
	       Underlying ,
	       Callable_or_Putable ,
	       Fixed_Annual ,
	       Variable_Annual ,
	       Attachment_Point ,
	       Detachment_Point ,
	       Prepayment ,
	       Counterparty_ID ,
	       Counterparty_Group ,
	       Counterparty_LEI ,
	       Ult_Counterparty_LEI ,
	       Counterparty_Code ,
	       Ult_Counterparty_Code ,
	       External_Rating ,
	       External_Rating_Agency ,
	       Identification_Code ,
	       Option_Delta ,
	       Notional_Amount ,
	       Long_or_Short ,
	       Contract_Dimension ,
	       Trigger_Value ,
	       Swap_Receive_Leg_Cur ,
	       Swap_Pay_Leg_Cur ,
	       Trade_Date ,
	       Unwind_Trigger ,
	       Max_Loss_Unwinding ,
	       Portfolio_Ticker ,
	       INSTRUMENTS_Id)
	SELECT @id ,
	       Position ,
	       Cusip ,
	       Security_ID ,
	       Security_ID_Type ,
	       CIC ,
	       CIC_Asset_Category ,
	       Coupon ,
	       Maturity ,
	       Currency ,
	       Country_Inssuance ,
	       Geographical ,
	       Security_Group ,
	       Security_Type ,
	       AG_Issue ,
	       Issuer_Name ,
	       Issuer_Sector ,
	       Issuer_Country ,
	       Parent_Issuer_Name ,
	       Issuer_LEI ,
	       Ult_Issuer_LEI ,
	       Issuer_Code_Type ,
	       Ult_Issuer_Code_Type ,
	       LEH_External_Rating ,
	       Ratings_Agency ,
	       Modified_Dur ,
	       Effective_Dur ,
	       Spread_Dur ,
	       Effective_Convexity ,
	       WAL ,
	       Yield_to_maturity ,
	       OAS ,
	       Original_Face ,
	       Current_Face ,
	       Market_Price ,
	       Dirty_Price ,
	       Price_Source ,
	       Base_Clean_MV ,
	       Local_Clean_MV ,
	       Base_Ful_MV ,
	       Local_Full_MV ,
	       FX_Rate ,
	       Local_Accrued ,
	       Accrued_Interest ,
	       Total_Par ,
	       Percent_Par ,
	       Structured_Product_Type ,
	       Capital_Protection ,
	       Collateral_Current_Balance ,
	       Collateral_Type ,
	       Underlying ,
	       Callable_or_Putable ,
	       Fixed_Annual ,
	       Variable_Annual ,
	       Attachment_Point ,
	       Detachment_Point ,
	       Prepayment ,
	       Counterparty_ID ,
	       Counterparty_Group ,
	       Counterparty_LEI ,
	       Ult_Counterparty_LEI ,
	       Counterparty_Code ,
	       Ult_Counterparty_Code ,
	       External_Rating ,
	       External_Rating_Agency ,
	       Identification_Code ,
	       Option_Delta ,
	       Notional_Amount ,
	       Long_or_Short ,
	       Contract_Dimension ,
	       Trigger_Value ,
	       Swap_Receive_Leg_Cur ,
	       Swap_Pay_Leg_Cur ,
	       Trade_Date ,
	       Unwind_Trigger ,
	       Max_Loss_Unwinding ,
	       Portfolio_Ticker ,
	       INSTRUMENTS_Id
	FROM AW_SRC.blackrock.awflat_solv2_qrt_data
	
END
