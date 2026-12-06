
db = db.getSiblingDB("library");
const col = db.catalog;
print("documents:", col.countDocuments());

const comments = ["Excellent", "Passionnant", "Un peu long", "A relire", "Moyen", "Classique"];
let ops = [];
col.find({}, { title_id: 1 }).forEach(d => {
  const n = Math.floor(Math.random() * 6);              
  const reviews = [];
  for (let i = 0; i < n; i++) {
    reviews.push({
      member_id: 1 + Math.floor(Math.random() * 5000),
      rating: 1 + Math.floor(Math.random() * 5),
      comment: comments[Math.floor(Math.random() * comments.length)],
      date: new Date(Date.now() - Math.floor(Math.random() * 700) * 86400000)
    });
  }
  ops.push({ updateOne: { filter: { _id: d._id }, update: { $set: { reviews } } } });
  if (ops.length === 1000) { col.bulkWrite(ops); ops = []; }
});
if (ops.length) col.bulkWrite(ops);

col.createIndex({ keywords: 1, year: -1 });
col.createIndex({ "authors.name": 1 });
col.createIndex({ "branches.branch_id": 1, "branches.available": 1 });

col.createIndex({ name: "text" }, { language_override: "text_lang" });
print("done, sample:"); printjson(col.findOne());