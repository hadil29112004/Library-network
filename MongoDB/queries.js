
db = db.getSiblingDB("library");
const col = db.catalog;

print("--- Q1 : history books published after 2000 (multikey index)");
printjson(col.find({ keywords: "history", year: { $gt: 2000 } }, { name: 1, year: 1, _id: 0 }).sort({ year: -1 }).limit(5).toArray());

print("--- Q2 [AGGREGATION] : top 10 authors by average rating (min 5 reviews)");
printjson(col.aggregate([
  { $unwind: "$authors" }, { $unwind: "$reviews" },
  { $group: { _id: "$authors.name", avg_rating: { $avg: "$reviews.rating" }, n: { $sum: 1 } } },
  { $match: { n: { $gte: 5 } } },
  { $sort: { avg_rating: -1, n: -1 } }, { $limit: 10 }
]).toArray());

print("--- Q3 [AGGREGATION] : available copies per branch (top 5)");
printjson(col.aggregate([
  { $unwind: "$branches" },
  { $group: { _id: "$branches.branch", copies: { $sum: "$branches.copies" }, available: { $sum: "$branches.available" } } },
  { $sort: { available: -1 } }, { $limit: 5 }
]).toArray());

print("--- Q4 : titles with at least one available copy in branch 1 ($elemMatch)");
printjson(col.find({ branches: { $elemMatch: { branch_id: 1, available: { $gt: 0 } } } }, { name: 1, _id: 0 }).limit(5).toArray());

print("--- Q5 : full-text search");
printjson(col.find({ $text: { $search: "Title 123" } }, { name: 1, _id: 0 }).limit(5).toArray());

print("--- Q6 [AGGREGATION] : reviews per month, last 6 months");
printjson(col.aggregate([
  { $unwind: "$reviews" },
  { $group: { _id: { $dateToString: { format: "%Y-%m", date: "$reviews.date" } }, reviews: { $sum: 1 }, avg: { $avg: "$reviews.rating" } } },
  { $sort: { _id: -1 } }, { $limit: 6 }
]).toArray());

print("--- Q7 : add a review atomically to one document");
printjson(col.updateOne({ title_id: 1 }, { $push: { reviews: { member_id: 1, rating: 5, comment: "Chef-d'oeuvre", date: new Date() } } }));