 

CREATE View [dbo].[V_Darwin_BankDetails_v6] as 
SELECT CAST(Substring(ISNULL(PAYEE_CD,''),1,10)     as CHAR(10))               as 'PAYEE_CD'         
         ,CAST(' ' as CHAR(20))                                                                               as 'Filler1'                                                              
         ,CAST(isnull(BankName,'') as CHAR(30))                                                                                 as 'BankName'
         ,CAST(' ' as CHAR(20))                                                                               as 'Filler2'                                                              
      ,CAST(isnull(Routing_Number,'') as CHAR(9))                                                                               as 'Routing_Number' 
         ,CAST(' ' as CHAR(20))                                                                               as 'Filler3'                                                              
      ,CAST(Account_Number as CHAR(20))                                                                              as 'Account_Number' 
         ,CAST(' ' as CHAR(20))                                                                               as 'Filler4'
      ,CAST(isnull(Standard_Entry_Class_Code,'') as CHAR(3))                                                                                 as 'Standard_Entry_Class_Code'   
         ,CAST(' ' as CHAR(20))                                                                               as 'Filler5'
      ,CAST(PAYMENTMETHOD as CHAR(20))                                                                              as 'PaymentMethod' 
	           ,CAST(' ' as CHAR(20))                                                                               as 'Filler6'
      ,CAST(Vendor_email as CHAR(50))                                                                              as 'Vendor_email' 

         FROM
       [dbo].[Darwin_BankDetails_v6]






