CREATE VIEW dbo.ZKFB_Claims_Section
AS
SELECT     FBFANO AS [Claim Mas ter Code], FBFBCD AS [Claim Section Code], FBFBNB AS [Claim Section Number], FBFBMN AS [ClS Mas ter Number], 
                      FBFBMS AS [ClS Mas ter Sequence], FBFBSS AS [ClS Section Sequence], FBFBSD AS [ClS Sect Detail Sequence], 
                      FBFBCV AS [ClS Coverage Sequence], FBK910 AS [ClS Product Code], FBK91A AS [ClS Product Sequence], FBK91B AS [ClS Section Type Code], 
                      FBK91C AS [ClS Sub-Section Type Code], FBFBCC AS [ClS Coverage Category], FBFBCT AS [ClS Coverage Type Code], 
                      FBFBNG AS [ClS Narrative Group Code], FBFBTL AS [Claim Section Title], FBFBAD AS [ClS Advised Date], FBFBL2 AS [ClS Loss Analysis 2 Code], 
                      FBFBRG AS [ClS Risk Grade Code], FBFBC1 AS [ClS Clas s 1 Code], FBFBC2 AS [ClS Clas s 2 Code], FBFBC3 AS [ClS Clas s 3 Code], 
                      FBFBC4 AS [ClS Clas s 4 Code], FBFBG1 AS [ClS General1 Code], FBFBG2 AS [ClS General2 Code], FBFBT1 AS [ClS Trade 1 Code], 
                      FBFBT2 AS [ClS Trade 2 Code], FBFB1A AS [ClS 1st Area Code], FBFB2A AS [ClS 2nd Area Code], FBFB3A AS [ClS 3rd Area Code], 
                      FBFBFC AS [ClS FIL Code], FBFBIG AS [ClS Item Group Code], FBFBIS AS [ClS Item Sequence], FBFBUS AS [ClS Unit Sequence], 
                      FBFBRC AS [ClS Risk Clas sification], FBFBLM AS [ClS Date of Las t Mvmt], FBFB1M AS [1st Mvmt Typ 1 Lst Moved], 
                      FBFB1F AS [1st Mvmt Typ 1 Finalised], FBFB1T AS [1st Mvmt Typ 1 TBA], FBFB2M AS [2nd Mvmt Typ 1 Lst Moved], 
                      FBFB2F AS [2nd Mvmt Typ 1 Finalised], FBFB2T AS [2nd Mvmt Typ 1 TBA], FBFB3M AS [3rd Mvmt Typ 1 Lst Moved], 
                      FBFB3F AS [3rd Mvmt Typ 1 Finalised], FBFB3T AS [3rd Mvmt Typ 1 TBA], FBFB4M AS [4th Mvmt Typ 1 Lst Moved], 
                      FBFB4F AS [4th Mvmt Typ 1 Finalised], FBFB4T AS [4th Mvmt Typ 1 TBA], FBFBLT AS [U/A Line Type], FBFBCN AS [ClS Claim Number], 
                      FBFBDL AS [ClS Date of Loss From], FBFBPG AS [ClS Partpn Group No.], FBFBPT AS [ClS Major Partpn Type]
FROM         dbo.ZKFBDF00_ClaimSection_WHS ZKFBDF00_ClaimSection_WHS_1

