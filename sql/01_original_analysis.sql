--sipariş tutarı hesabı

SELECT OrderID,  sum(UnitPrice*Quantity*(1-Discount)) sipariş_tutari FROM OrderDetails
GROUP BY OrderID


--1. Toplam sipariş sayısını, gönderilmiş sipariş sayısını, geciken sipariş sayısını ve genel Late Shipment Rate değerini hesaplayın

SELECT toplam_siparis_sayisi, gonderilen_siparis_sayisi, geciken_siparis_adedi,
geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi AS late_shipment_rate
FROM

(SELECT COUNT(OrderID) toplam_siparis_sayisi, 
COUNT(ShippedDate) gonderilen_siparis_sayisi,
COUNT(
    case    
    when ShippedDate > RequiredDate
    then 1 
    end)
     AS geciken_siparis_adedi

FROM Orders) a

--2. Yıllara göre sipariş sayısını ve Late Shipment Rate değerini karşılaştırın.

SELECT yil, toplam_siparis_sayisi, geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi AS late_shipment_rate FROM

(SELECT YEAR(OrderDate) AS yil , 
COUNT(OrderID) AS toplam_siparis_sayisi, 
COUNT(ShippedDate) AS gonderilen_siparis_sayisi,
COUNT(
    case   
    when ShippedDate > RequiredDate 
    then 1
    end 
) AS geciken_siparis_adedi  

FROM Orders
GROUP BY YEAR(OrderDate)) a

--3. Gönderim ülkesine göre Late Shipment Rate hesaplayın.

SELECT ShipCountry, geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi AS late_shipment_rate 
FROM
(SELECT ShipCountry, 
COUNT(ShippedDate) gonderilen_siparis_sayisi,
COUNT(
    case    
    when ShippedDate > RequiredDate 
    then 1
    end   
) geciken_siparis_adedi
 FROM Orders
GROUP BY ShipCountry) a

--4. Sipariş tutarını anlamlı gruplara ayırarak Late Shipment Rate değerlerini karşılaştırın.
  
  ---sipariş tutarının min, max ve ortalama değerlerini bulmak
SELECT MIN(siparis_tutari) min, MAX(siparis_tutari) max, AVG(siparis_tutari) ortalama FROM
(SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
GROUP BY OrderID) a


 ---sipariş tutarlarını ortalama üstü ve altı olarak incelemek ve 2 gruba ayırarak sayıları bulmak
SELECT 
CASE   
WHEN siparis_tutari < 1525.05 THEN 'ortalama alti'
else 'ortalama üstü'
END AS tutar_grubu,
COUNT(*) AS siparis_sayisi
FROM 
(SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
GROUP BY OrderID) a
GROUP BY CASE   
WHEN siparis_tutari < 1525.05 THEN 'ortalama alti'
else 'ortalama üstü'
END

 --- sipariş tutarlarının medyanını bulma(415. ve 416. satır)
SELECT * FROM 
(SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
GROUP BY OrderID) a
ORDER BY siparis_tutari 
OFFSET 414 ROWS
FETCH NEXT 2 ROWS ONLY

 ---208. ve 623. değeri bulma(çeyreklikleri)

 SELECT * FROM 
(SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
GROUP BY OrderID) a
ORDER BY siparis_tutari 
OFFSET 208 ROWS
FETCH NEXT 1 ROWS ONLY

 SELECT * FROM 
(SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
GROUP BY OrderID) a
ORDER BY siparis_tutari 
OFFSET 622 ROWS
FETCH NEXT 1 ROWS ONLY


----sipariş tutarına göre 4 gruba ayıralım
SELECT siparis_tutar_grubu, geciken_siparis_adedi*100.0/gonderilen_siparis_sayisi AS 'late_shipment_rate(%)'
FROM
(SELECT siparis_tutar_grubu , COUNT(ShippedDate) gonderilen_siparis_sayisi,
COUNT(
    CASE 
    WHEN ShippedDate > RequiredDate 
    THEN 1
    END
) AS geciken_siparis_adedi
FROM
    (SELECT a.OrderID, o.RequiredDate , o.shippeddate, 
        CASE
        WHEN siparis_tutari < 456 THEN '1-Düşük'
        WHEN siparis_tutari < 943 THEN '2-Orta'
        WHEN siparis_tutari < 1885 THEN '3-Yüksek'
        ELSE '4- Çok Yüksek'
        END AS siparis_tutar_grubu FROM 
            (SELECT OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari FROM OrderDetails
            GROUP BY OrderID) a
        LEFT JOIN Orders o
        ON a.OrderID = o.OrderID) b  
GROUP BY siparis_tutar_grubu) c
ORDER BY siparis_tutar_grubu


---5. Çalışanların yönettiği siparişlerde sipariş sayısı, satış tutarı ve Late Shipment Rate değerini karşılaştırın.

SELECT * FROM Employees
SELECT * FROM Orders
SELECT * FROM OrderDetails

SELECT EmployeeID, siparis_sayisi, satis_tutari, geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi AS late_shipment_rate
FROM
(SELECT o.EmployeeID, COUNT(DISTINCT o.OrderID) siparis_sayisi, sum(od.UnitPrice*od.Quantity*(1-od.Discount)) satis_tutari,
COUNT(
       distinct case   
    when o.ShippedDate is not null
    then o.OrderID end) as gonderilen_siparis_sayisi, COUNT(
  distinct  case   
    when ShippedDate > RequiredDate then o.orderid 
    end 
) AS geciken_siparis_adedi
FROM Orders o
LEFT JOIN OrderDetails od
ON o.OrderID = od.OrderID
GROUP BY EmployeeID) a

--6. Müşterilerin sipariş sıklığını, ortalama sipariş tutarını ve Late Shipment Rate değerini inceleyin.


SELECT CustomerID, siparis_sayisi,gonderilen_siparis_sayisi , CASE   
WHEN siparis_sayisi >1
THEN DATEDIFF(DAY, ilk_siparis_tarihi,son_siparis_tarihi)*1.0/(siparis_sayisi-1) 
ELSE NULL
END AS siparis_sikligi,
ortalama_siparis_tutari , geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi AS late_shipment_rate 
FROM
(SELECT CustomerID,  MAX(OrderDate) son_siparis_tarihi,
MIN(OrderDate) ilk_siparis_tarihi,
AVG(siparis_tutari) ortalama_siparis_tutari,
COUNT(OrderID) siparis_sayisi, COUNT(CASE   
WHEN ShippedDate > RequiredDate
THEN 1 END) AS geciken_siparis_adedi,
COUNT(ShippedDate) gonderilen_siparis_sayisi
FROM
(SELECT O.OrderID,O.CustomerID, O.OrderDate, o.RequiredDate, o.ShippedDate, SUM(OD.Quantity*OD.UnitPrice*(1-OD.Discount)) AS siparis_tutari
FROM Orders O 
LEFT JOIN OrderDetails OD   
ON O.OrderID = OD.OrderID
GROUP BY O.OrderID, O.CustomerID, O.OrderDate,o.RequiredDate, o.ShippedDate ) A
GROUP BY CustomerID) B

--7. Müşteri ülkesi ile gönderim ülkesini birlikte analiz edin.


SELECT ulke_durumu, SUM(geciken_siparis_adedi) toplam_geciken,SUM(gonderilen_siparis_sayisi) toplam_gonderilen,
CASE WHEN   SUM(gonderilen_siparis_sayisi) > 0 
THEN SUM(geciken_siparis_adedi)*1.0/SUM(gonderilen_siparis_sayisi)
ELSE NULL END AS late_shipment_rate   FROM
(SELECT CustomerID, COUNT(OrderID) siparis_sayisi, gonderim_ulkesi, musteri_ulkesi, ulke_durumu,COUNT(ShippedDate) gonderilen_siparis_sayisi ,
COUNT(CASE   
WHEN ShippedDate > RequiredDate 
THEN 1 END) AS geciken_siparis_adedi
FROM
(SELECT C.CustomerID, O.OrderID,
o.ShipCountry gonderim_ulkesi,
c.Country musteri_ulkesi, O.ShippedDate, O.RequiredDate, 
CASE
WHEN o.ShipCountry = c.Country THEN 'AYNI'
ELSE 'FARKLI' END AS ulke_durumu
FROM Customers C
LEFT JOIN Orders O
ON O.CustomerID = C.CustomerID) A
GROUP BY CustomerID, gonderim_ulkesi, musteri_ulkesi, ulke_durumu) B
GROUP BY ulke_durumu

---8. Müşterilerin ilk siparişlerinde Late Shipment Rate değerini hesaplayın.
SELECT teslim_durumu, musteri_sayisi, musteri_sayisi*1.0/SUM(musteri_sayisi)OVER() late_shipment_rate FROM
(SELECT teslim_durumu, COUNT(CustomerID) musteri_sayisi FROM
(SELECT A.CustomerID, A.ilk_siparis_tarihi,CASE WHEN ShippedDate IS NULL THEN 'GÖNDERİLMEDİ' WHEN ShippedDate > RequiredDate THEN 'GECİKTİ' ELSE 'ZAMANINDA' END AS teslim_durumu FROM
(SELECT C.CustomerID, MIN(O.OrderDate) ilk_siparis_tarihi FROM Customers C
LEFT JOIN Orders O  
ON C.CustomerID = O.CustomerID
GROUP BY C.CustomerID) A   
INNER JOIN Orders O   
ON A.CustomerID = O.CustomerID AND A.ilk_siparis_tarihi = O.OrderDate) B
GROUP BY teslim_durumu) C

---9. Kategori bazında satış tutarı, satılan miktar ve sipariş sayısını inceleyin.

SELECT * FROM Categories
SELECT * FROM Orders
SELECT * FROM OrderDetails
SELECT * FROM Products

SELECT A.CategoryName, COUNT(DISTINCT OrderID) siparis_sayisi, SUM(UnitPrice*Quantity*(1-Discount)) satis_tutari, SUM(Quantity) satilan_miktar
FROM
(SELECT C.CategoryID, C.CategoryName, P.ProductID FROM Categories C  
LEFT JOIN Products P  
ON P.CategoryID = C.CategoryID) A   
LEFT JOIN OrderDetails OD
ON A.ProductID = OD.ProductID
GROUP BY A.CategoryName

----10. Kategori bazında Late Shipment Rate hesaplayın.

SELECT CategoryName, siparis_sayisi, gonderilen_siparis_sayisi, geciken_siparis_adedi, geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi late_shipment_rate FROM
(SELECT CategoryName, COUNT(DISTINCT OrderID) siparis_sayisi, COUNT(DISTINCT CASE WHEN ShippedDate IS NOT NULL THEN OrderID END) gonderilen_siparis_sayisi ,
COUNT(DISTINCT CASE WHEN ShippedDate > RequiredDate THEN OrderID END) AS geciken_siparis_adedi FROM
(SELECT CategoryName, B.OrderID, RequiredDate, ShippedDate FROM
(SELECT A.CategoryName, OD.OrderID
FROM
(SELECT C.CategoryID,C.CategoryName, P.ProductID FROM Categories C  
LEFT JOIN Products P  
ON P.CategoryID = C.CategoryID) A   
LEFT JOIN OrderDetails OD
ON A.ProductID = OD.ProductID ) B
LEFT JOIN Orders O
ON B.OrderID = O.OrderID) D
GROUP BY CategoryName) E

---11. Ürün bazında satış tutarı ve satış miktarını inceleyip en yüksek satışa sahip ilk 10 ürünü bulun.

SELECT top 10 ProductName, SUM(OD.UnitPrice*Quantity*(1-Discount)) satis_tutari, SUM(Quantity) satis_miktari FROM Products P  
LEFT JOIN OrderDetails OD  
ON OD.ProductID = P.ProductID
GROUP BY ProductName
ORDER BY satis_tutari DESC

---12. İndirim gruplarına göre satış tutarı ve Late Shipment Rate değerini karşılaştırın.

SELECT Discount, siparis_sayisi, gonderilen_siparis_sayisi, geciken_siparis_adedi, CASE WHEN gonderilen_siparis_sayisi>0 
THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi
ELSE NULL END AS late_shipment_rate FROM
(SELECT Discount, COUNT(DISTINCT O.OrderID) siparis_sayisi, COUNT(DISTINCT CASE WHEN ShippedDate IS NOT NULL THEN O.OrderID END) AS gonderilen_siparis_sayisi, 
COUNT(DISTINCT CASE WHEN ShippedDate>RequiredDate THEN O.OrderID END ) AS geciken_siparis_adedi
FROM OrderDetails OD  
LEFT JOIN Orders O 
ON O.OrderID = OD.OrderID
GROUP BY Discount) A

---13. Siparişlerin ortalama sevkiyat süresini, ortalama Freight değerini ve genel Late Shipment Rate değerini hesaplayın.

SELECT COUNT(OrderID) siparis_sayisi, AVG(sevkiyat_suresi) ortalama_sevkiyat_suresi, AVG(Freight) ortalama_freight, 
COUNT(CASE WHEN gun_farki <0 THEN 1 END)*1.0/COUNT(CASE WHEN ShippedDate IS NOT NULL THEN 1 END) AS late_shipment_rate
FROM
(SELECT OrderID, DATEDIFF(DAY, OrderDate,ShippedDate) sevkiyat_suresi, Freight,ShippedDate,
DATEDIFF(DAY,ShippedDate,RequiredDate) gun_farki
FROM Orders) A

---14. Taşıyıcı (Shipper) bazında sipariş sayısı, ortalama Freight ve Late Shipment Rate değerini karşılaştırın.

SELECT CompanyName, siparis_sayisi, ortalama_freight, gonderilen_siparis_sayisi, 
geciken_siparis_adedi, CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi ELSE NULL END AS late_shipment_rate
FROM
(SELECT CompanyName, COUNT(OrderID) siparis_sayisi, AVG(Freight) ortalama_freight,COUNT(ShippedDate) gonderilen_siparis_sayisi, 
COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) AS geciken_siparis_adedi
FROM
(SELECT CompanyName, OrderID, Freight, ShippedDate, RequiredDate FROM Shippers S   
LEFT JOIN Orders O  
ON O.ShipVia = S.ShipperID) A
GROUP BY CompanyName) B

---15. Sevkiyat süresini gruplara ayırıp Late Shipment Rate değerlerini karşılaştırın.

SELECT sevkiyat_sure_grubu, gonderilen_siparis_sayisi,geciken_siparis_adedi, 
CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END AS late_shipment_rate
FROM
(SELECT sevkiyat_sure_grubu, COUNT(ShippedDate) gonderilen_siparis_sayisi, COUNT(CASE WHEN ShippedDate> RequiredDate THEN 1 END) geciken_siparis_adedi 
FROM
(SELECT CASE
WHEN sevkiyat_suresi IS NULL THEN 'GONDERİLMEDİ'
WHEN sevkiyat_suresi <=5 THEN '1-ÇOK HIZLI'
WHEN sevkiyat_suresi <=10 THEN '2-HIZLI'
WHEN sevkiyat_suresi <=15 THEN '3-ORTA'
WHEN sevkiyat_suresi <=20 THEN '4-YAVAŞ'
ELSE '5-ÇOK YAVAŞ' END AS sevkiyat_sure_grubu, ShippedDate,RequiredDate FROM
(SELECT OrderID, DATEDIFF(DAY, OrderDate, ShippedDate) sevkiyat_suresi, ShippedDate,RequiredDate FROM Orders) A)B
GROUP BY sevkiyat_sure_grubu) C

----16. ShipCountry ve Shipper birlikte ele alındığında hangi kombinasyonlarda Late Shipment Rate yükselmektedir?

SELECT CompanyName, ShipCountry, gonderilen_siparis_sayisi, geciken_siparis_adedi, 
CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END AS late_shipment_rate
FROM
(SELECT CompanyName, ShipCountry, COUNT(ShippedDate) gonderilen_siparis_sayisi, 
COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) geciken_siparis_adedi FROM
(SELECT O.ShipVia, S.CompanyName, O.ShipCountry, O.ShippedDate, O.RequiredDate FROM Orders O  
LEFT JOIN Shippers S  
ON O.ShipVia = S.ShipperID) A   
GROUP BY CompanyName, ShipCountry) B
ORDER BY late_shipment_rate DESC

---17. Yüksek tutarlı siparişlerde Late Shipment Rate değerini inceleyin.

SELECT Yuksek_tutarli_siparis_adedi, Yuksek_tutarli_siparis_tutar_ortalamasi,gonderilen_siparis_sayisi,geciken_siparis_adedi,
CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END late_shipment_rate FROM
(SELECT COUNT(OrderID) Yuksek_tutarli_siparis_adedi, AVG(siparis_tutari) Yuksek_tutarli_siparis_tutar_ortalamasi, COUNT(ShippedDate) gonderilen_siparis_sayisi,
COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) AS geciken_siparis_adedi
FROM
(SELECT O.OrderID, SUM(UnitPrice*Quantity*(1-Discount)) siparis_tutari, ShippedDate, RequiredDate  FROM Orders O 
LEFT JOIN OrderDetails OD
ON O.OrderID = OD.OrderID
GROUP BY O.OrderID, ShippedDate, RequiredDate
HAVING SUM(UnitPrice*Quantity*(1-Discount)) > 1885) A) B

---18. Yüksek Freight ile uzun sevkiyat süresinin birlikte görüldüğü siparişleri analiz edin.

--YÜKSEK FREIGHT HESAPLAMA
SELECT AVG(Freight) AS MEDYAN_FREIGHT FROM
(SELECT Freight, ROW_NUMBER() OVER(ORDER BY Freight) AS SIRA,
COUNT(*) OVER() Toplam FROM Orders
WHERE Freight IS NOT NULL ) A
WHERE SIRA IN ((Toplam+1)/2, (Toplam+2)/2)

SELECT siparis_sayisi, ortalama_freight,ortalama_sevkiyat_suresi,geciken_siparis_adedi, 
CASE WHEN gonderilen_siparis_sayisi> 0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END AS late_shipment_rate
FROM
(SELECT COUNT(OrderID) AS siparis_sayisi, AVG(Freight) AS ortalama_freight, AVG(sevkiyat_suresi) AS ortalama_sevkiyat_suresi, 
COUNT( CASE WHEN  ShippedDate>RequiredDate THEN 1 END) AS geciken_siparis_adedi, COUNT(ShippedDate) gonderilen_siparis_sayisi FROM
(SELECT * FROM
(SELECT OrderID,Freight, DATEDIFF(DAY,OrderDate,ShippedDate)AS sevkiyat_suresi ,ShippedDate,RequiredDate  FROM  Orders) A
WHERE sevkiyat_suresi > 15
AND Freight > (SELECT AVG(Freight) AS MEDYAN_FREIGHT FROM
(SELECT Freight, ROW_NUMBER() OVER(ORDER BY Freight) AS SIRA,
COUNT(*) OVER() Toplam FROM Orders
WHERE Freight IS NOT NULL ) A
WHERE SIRA IN ((Toplam+1)/2, (Toplam+2)/2))) C) D

--Freight değeri medyanın üzerinde olan ve sevkiyat süresi 15 günü aşan 41 sipariş tespit edilmiştir. 
--Bu siparişlerin ortalama Freight değeri 209,91, ortalama sevkiyat süresi ise 25 gündür. 
--Toplam 18 siparişin planlanan tarihten sonra gönderildiği ve gecikme oranının %43,90 olduğu görülmüştür. 
--Bulgular, incelenen sipariş grubunda yüksek bir gecikme oranına işaret etmektedir. 
--Bununla birlikte, yüksek Freight ile gecikme arasında ilişki bulunduğunu değerlendirebilmek için diğer sipariş gruplarıyla karşılaştırma yapılması gerekmektedir.

--19. Employee × Shipper bazında en yüksek Late Shipment Rate değerine sahip, en az 5 sipariş içeren ilk 10 kombinasyonu bulun.

SELECT * FROM Employees
SELECT * FROM Shippers
SELECT * FROM Orders

SELECT TOP 10 EmployeeID,FirstName,LastName,CompanyName,siparis_sayisi,gonderilen_siparis_sayisi,geciken_siparis_adedi,
CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END AS late_shipment_rate FROM
(SELECT EmployeeID,FirstName,LastName, CompanyName,COUNT(OrderID) siparis_sayisi, COUNT(ShippedDate) gonderilen_siparis_sayisi, 
COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) geciken_siparis_adedi FROM
(SELECT E.EmployeeID,E.FirstName,E.LastName,O.OrderID,O.ShippedDate,O.RequiredDate,O.ShipVia FROM Employees E
LEFT JOIN Orders O
ON O.EmployeeID = E.EmployeeID) A
LEFT JOIN Shippers S
ON A.ShipVia = S.ShipperID
GROUP BY EmployeeID,FirstName,LastName,CompanyName
HAVING COUNT(OrderID)>=5) B
ORDER BY late_shipment_rate DESC

--20. Sipariş tutarı grupları için LiftScore hesaplayın: Grup Late Shipment Rate / Genel Late Shipment Rate.

WITH SIPARISTUTARLARI AS
(SELECT O.OrderID, SUM(UnitPrice*Quantity*(1-Discount)) AS siparis_tutari, O.ShippedDate,O.RequiredDate FROM Orders O
LEFT JOIN OrderDetails OD
ON O.OrderID=OD.OrderID
GROUP BY O.OrderID,ShippedDate,RequiredDate),
SIPARISGRUPLARI AS (
    SELECT OrderID,ShippedDate,RequiredDate, siparis_tutari, CASE
        WHEN siparis_tutari < 456 THEN '1-Düşük'
        WHEN siparis_tutari < 943 THEN '2-Orta'
        WHEN siparis_tutari < 1885 THEN '3-Yüksek'
        ELSE '4- Çok Yüksek'
        END AS siparis_tutar_grubu 
    FROM SIPARISTUTARLARI),
GRUP_LSR AS
(SELECT siparis_tutar_grubu,siparis_sayisi,toplam_siparis_tutari,gonderilen_siparis_sayisi,geciken_siparis_adedi,
CASE WHEN gonderilen_siparis_sayisi>0 THEN geciken_siparis_adedi*1.0/gonderilen_siparis_sayisi END AS late_shipment_rate, 
SUM(geciken_siparis_adedi)OVER()*1.0/NULLIF(SUM(gonderilen_siparis_sayisi)OVER(),0) genel_lsr FROM
    (SELECT siparis_tutar_grubu,COUNT(OrderID) siparis_sayisi, SUM(siparis_tutari) toplam_siparis_tutari, COUNT(ShippedDate) gonderilen_siparis_sayisi,
    COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) AS geciken_siparis_adedi FROM SIPARISGRUPLARI
    GROUP BY siparis_tutar_grubu)A
),
LSR_KARSILASTIRMA AS (
    SELECT siparis_tutar_grubu,late_shipment_rate, genel_lsr  FROM GRUP_LSR
) SELECT siparis_tutar_grubu,late_shipment_rate,GENEL_LSR, late_shipment_rate/NULLIF(GENEL_LSR,0) AS LIFT_SCORE FROM LSR_KARSILASTIRMA

--Sipariş tutarı gruplarına göre gerçekleştirilen LiftScore analizinde, orta tutarlı siparişlerin 1,185 LiftScore ile genel gecikme oranının yaklaşık 
--%18,48 üzerinde olduğu belirlenmiştir. Çok yüksek tutarlı siparişlerde de genel ortalamanın üzerinde gecikme görülürken, düşük tutarlı siparişlerde gecikme oranı 
--genel ortalamanın altında kalmıştır. Bu nedenle orta tutarlı siparişlerin gecikme nedenlerinin taşıyıcı, çalışan ve sevkiyat hazırlık süresi açısından ayrıca 
--incelenmesi önerilmektedir.

--21. Shipper bazında Late Shipment Rate değerinin genel orandan farkını hesaplayın.

WITH COMPANY AS
(SELECT ShipperID,CompanyName,COUNT(ShippedDate) gonderilen_siparis_sayisi, COUNT(CASE WHEN ShippedDate>RequiredDate THEN 1 END) AS geciken_siparis_adedi 
FROM Shippers S
LEFT JOIN Orders O
ON O.ShipVia = S.ShipperID
GROUP BY CompanyName,ShipperID),
GENEL_LSR AS
(SELECT shipperID,CompanyName,geciken_siparis_adedi*1.0/NULLIF(gonderilen_siparis_sayisi,0) GRUP_LSR, 
SUM(geciken_siparis_adedi)OVER()*1.0/NULLIF(SUM(gonderilen_siparis_sayisi)OVER(),0) late_shipment_rate
FROM COMPANY

)
 SELECT shipperID,CompanyName,Grup_Lsr, late_shipment_rate, Grup_Lsr-late_shipment_rate AS LSR_FARKI FROM GENEL_LSR

 ---22. ShipCountry × Shipper × OrderValueSegment kırılımını analiz edin.



WITH SiparisTutarlari AS
(SELECT O.OrderID,CompanyName,ShipCountry,ShippedDate,RequiredDate,SUM(Quantity*UnitPrice*(1-Discount)) siparis_tutari FROM Orders O
LEFT JOIN OrderDetails OD
ON O.OrderID = OD.OrderID
LEFT JOIN Shippers S
ON O.ShipVia = S.ShipperID
GROUP BY O.OrderID,ShipCountry,ShippedDate,RequiredDate,CompanyName),
SiparisGruplari AS
(SELECT OrderID, CompanyName,ShipCountry,ShippedDate,RequiredDate,siparis_tutari,
CASE
        WHEN siparis_tutari < 456 THEN '1-Düşük'
        WHEN siparis_tutari < 943 THEN '2-Orta'
        WHEN siparis_tutari < 1885 THEN '3-Yüksek'
        ELSE '4- Çok Yüksek'
        END AS siparis_tutar_grubu 
FROM SiparisTutarlari)
SELECT CompanyName,ShipCountry,siparis_tutar_grubu,COUNT(orderID) siparis_sayisi,COUNT(shippeddate) gonderilen_siparis_sayisi,
COUNT(CASE WHEN Shippeddate>requireddate THEN 1 END) AS geciken_siparis_adedi, 
COUNT(CASE WHEN Shippeddate>requireddate THEN 1 END)*1.0/NULLIF(COUNT(ShippedDate),0) late_shipment_rate
 FROM SiparisGruplari
GROUP BY CompanyName,ShipCountry,siparis_tutar_grubu

---23. Siparişleri sevkiyat gerçekleşmeden önce bilinebilecek özelliklerle kural tabanlı bir OperationalRiskScore ile sıralayın.

SELECT teslim_suresi,COUNT(teslim_suresi) FROM
(SELECT DATEDIFF(DAY,OrderDate,RequiredDate) teslim_suresi FROM Orders) A
GROUP BY teslim_suresi

SELECT ürün_cesidi,COUNT(ürün_cesidi) FROM
(SELECT OrderID, COUNT(DISTINCT ProductID) ürün_cesidi FROM OrderDetails
GROUP BY OrderID) A
GROUP BY ürün_cesidi

WITH TeslimSureleri AS
(SELECT OrderID,OrderDate,RequiredDate,DATEDIFF(DAY,OrderDate,RequiredDate) teslim_suresi FROM Orders),
Teslim_Sure_Gruplari AS
(SELECT OrderID,OrderDate,RequiredDate, 
CASE
WHEN teslim_suresi = 14 THEN 30
WHEN teslim_suresi = 28 THEN 20
WHEN teslim_suresi = 42 THEN 10
ELSE 0
END AS teslim_suresine_gore_risk_puani
FROM TeslimSureleri),
SiparisTutarlari AS
(SELECT O.OrderID, SUM(UnitPrice*Quantity*(1-Discount)) siparis_tutari FROM Orders O
LEFT JOIN OrderDetails OD
ON O.OrderID = OD.OrderID
GROUP BY O.OrderID),
SiparisTutarGruplari AS
(SELECT OrderID,siparis_tutari,CASE
        WHEN siparis_tutari < 456 THEN 2
        WHEN siparis_tutari < 943 THEN 4
        WHEN siparis_tutari < 1885 THEN 6
        ELSE 8
        END AS siparis_tutar_grubu_risk_puani  

FROM SiparisTutarlari),

Uruncesidi AS
(
    SELECT OrderID,COUNT(DISTINCT ProductID) urun_cesidi FROM OrderDetails
    GROUP BY OrderID

),
UrunCesidiGruplari AS
(SELECT OrderID,urun_cesidi, 
CASE 
WHEN urun_cesidi <= 1 THEN 0
WHEN urun_cesidi <= 3 THEN 3
WHEN urun_cesidi <= 4 THEN 6
ELSE 10
END AS urun_cesitliligi_risk_puani
FROM Uruncesidi),
RiskPuanlari AS
(
    SELECT T.OrderID,S.siparis_tutar_grubu_risk_puani,T.teslim_suresine_gore_risk_puani,U.urun_cesitliligi_risk_puani FROM Teslim_Sure_Gruplari T
    LEFT JOIN SiparisTutarGruplari S
    ON T.OrderID = S.OrderID
    LEFT JOIN UrunCesidiGruplari U
    ON t.orderID = U.OrderID
),
TotalRiskPuani AS
(SELECT OrderID,siparis_tutar_grubu_risk_puani,teslim_suresine_gore_risk_puani,urun_cesitliligi_risk_puani,
siparis_tutar_grubu_risk_puani+teslim_suresine_gore_risk_puani+urun_cesitliligi_risk_puani AS OperationalRiskScore
FROM RiskPuanlari)
SELECT * FROM TotalRiskPuani

---24. OperationalRiskScore seviyelerine göre gerçek Late Shipment Rate değerini ölçün.

WITH TeslimSureleri AS
(SELECT OrderID,OrderDate,RequiredDate,DATEDIFF(DAY,OrderDate,RequiredDate) teslim_suresi FROM Orders),
Teslim_Sure_Gruplari AS
(SELECT OrderID,OrderDate,RequiredDate, 
CASE
WHEN teslim_suresi = 14 THEN 30
WHEN teslim_suresi = 28 THEN 20
WHEN teslim_suresi = 42 THEN 10
ELSE 0
END AS teslim_suresine_gore_risk_puani
FROM TeslimSureleri),
SiparisTutarlari AS
(SELECT O.OrderID, SUM(UnitPrice*Quantity*(1-Discount)) siparis_tutari FROM Orders O
LEFT JOIN OrderDetails OD
ON O.OrderID = OD.OrderID
GROUP BY O.OrderID),
SiparisTutarGruplari AS
(SELECT OrderID,siparis_tutari,CASE
        WHEN siparis_tutari < 456 THEN 2
        WHEN siparis_tutari < 943 THEN 4
        WHEN siparis_tutari < 1885 THEN 6
        ELSE 8
        END AS siparis_tutar_grubu_risk_puani  

FROM SiparisTutarlari),

Uruncesidi AS
(
    SELECT OrderID,COUNT(DISTINCT ProductID) urun_cesidi FROM OrderDetails
    GROUP BY OrderID
),
UrunCesidiGruplari AS
(SELECT OrderID,urun_cesidi, 
CASE 
WHEN urun_cesidi <= 1 THEN 0
WHEN urun_cesidi <= 3 THEN 3
WHEN urun_cesidi <= 4 THEN 6
ELSE 10
END AS urun_cesitliligi_risk_puani
FROM Uruncesidi),
RiskPuanlari AS
(
    SELECT T.OrderID,S.siparis_tutar_grubu_risk_puani,T.teslim_suresine_gore_risk_puani,U.urun_cesitliligi_risk_puani FROM Teslim_Sure_Gruplari T
    LEFT JOIN SiparisTutarGruplari S
    ON T.OrderID = S.OrderID
    LEFT JOIN UrunCesidiGruplari U
    ON t.orderID = U.OrderID
),
TotalRiskPuani AS
(SELECT OrderID,siparis_tutar_grubu_risk_puani,teslim_suresine_gore_risk_puani,urun_cesitliligi_risk_puani,
siparis_tutar_grubu_risk_puani+teslim_suresine_gore_risk_puani+urun_cesitliligi_risk_puani AS OperationalRiskScore
FROM RiskPuanlari),
RiskSeviyeleri AS
(
    SELECT orderID,OperationalRiskScore,
    CASE
    WHEN OperationalRiskScore <= 20 THEN 'DUSUK'
    WHEN OperationalRiskScore <= 30 THEN 'ORTA'
    WHEN OperationalRiskScore <= 40 THEN 'YUKSEK'
    ELSE 'COK YUKSEK'
    END AS RiskSeviyesi FROM TotalRiskPuani)
    SELECT R.RiskSeviyesi, COUNT(*) AS toplam_siparis_sayisi,COUNT(O.ShippedDate) gonderilen_siparis_sayisi,
    COUNT(CASE WHEN O.ShippedDate>O.RequiredDate THEN 1 END)AS geciken_siparis_adedi,
    COUNT( CASE WHEN O.ShippedDate>O.RequiredDate THEN 1 END )*1.0/NULLIF(COUNT(o.ShippedDate),0) late_shipment_rate
    FROM RiskSeviyeleri R
    LEFT JOIN Orders O
    ON O.OrderID = R.OrderID
    GROUP BY R.RiskSeviyesi

--Siparişler; teslimat süresi, sipariş tutarı ve ürün çeşitliliği kriterleri kullanılarak hesaplanan OperationalRiskScore değerlerine göre dört risk seviyesine ayrılmıştır.
--Analiz sonucunda düşük risk grubunda %0, orta risk grubunda %3,46, yüksek risk grubunda %6,43 ve çok yüksek risk grubunda %14,81 gecikme oranı gözlemlenmiştir.
--Risk seviyesi yükseldikçe gerçek Late Shipment Rate değerinin de düzenli olarak arttığı belirlenmiştir. Özellikle çok yüksek risk grubunun gecikme oranı, 
--orta risk grubunun yaklaşık 4,29 katıdır.Bu bulgular, geliştirilen kural tabanlı risk puanlama yaklaşımının gecikme eğilimi yüksek siparişleri önceliklendirmede faydalı 
--olabileceğini göstermektedir. Bununla birlikte modelin güvenilirliğinin farklı dönemlere ait verilerle ayrıca test edilmesi önerilmektedir.
